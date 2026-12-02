#include "taskbar_player.h"
#include <algorithm>
#include <dwmapi.h>
#include <objidl.h>
namespace Gdiplus { using std::min; using std::max; }
#include <gdiplus.h>
#include <flutter/standard_method_codec.h>
#include "resource.h"

namespace {
using Value = flutter::EncodableValue;
using Map = flutter::EncodableMap;
constexpr UINT kPrevious = 0x5040, kToggle = 0x5041, kNext = 0x5042;
std::wstring Wide(const std::string& text) {
  const int size = MultiByteToWideChar(CP_UTF8, 0, text.c_str(), -1, nullptr, 0);
  if (size <= 1) return {};
  std::wstring wide(size, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.c_str(), -1, wide.data(), size);
  wide.pop_back();
  return wide;
}
template<typename T> T Read(const Map& map, const char* key) {
  const auto found = map.find(Value(key));
  if (found != map.end()) {
    if (const auto value = std::get_if<T>(&found->second)) return *value;
  }
  return {};
}
HICON ControlIcon(int index) {
  Gdiplus::Bitmap image(32, 32, PixelFormat32bppARGB);
  Gdiplus::Graphics graphics(&image);
  graphics.SetSmoothingMode(Gdiplus::SmoothingModeAntiAlias);
  graphics.Clear(Gdiplus::Color(0, 0, 0, 0));
  Gdiplus::SolidBrush disc(Gdiplus::Color(255, 63, 65, 74));
  Gdiplus::SolidBrush ink(Gdiplus::Color(255, 255, 255, 255));
  graphics.FillEllipse(&disc, 1, 1, 30, 30);
  if (index == 2) {
    graphics.FillRectangle(&ink, 10, 9, 4, 14);
    graphics.FillRectangle(&ink, 18, 9, 4, 14);
  } else {
    const bool left = index == 0;
    Gdiplus::Point triangle[] = {{left ? 21 : 11, 9}, {left ? 10 : 22, 16}, {left ? 21 : 11, 23}};
    graphics.FillPolygon(&ink, triangle, 3);
    if (index != 1) graphics.FillRectangle(&ink, left ? 8 : 22, 9, 2, 14);
  }
  HICON result = nullptr;
  image.GetHICON(&result);
  return result;
}
}

TaskbarPlayer::TaskbarPlayer(HWND window, flutter::BinaryMessenger* messenger)
    : window_(window), created_(RegisterWindowMessageW(L"TaskbarButtonCreated")),
      media_(window) {
  Gdiplus::GdiplusStartupInput input;
  if (Gdiplus::GdiplusStartup(&graphics_, &input, nullptr) == Gdiplus::Ok) {
    for (int index = 0; index < 4; ++index) icons_[index] = ControlIcon(index);
  }
  channel_ = std::make_unique<flutter::MethodChannel<Value>>(messenger, "aonia/taskbar", &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    const auto data = call.arguments() ? std::get_if<Map>(call.arguments()) : nullptr;
    if (!data || call.method_name() != "update") { result->NotImplemented(); return; }
    active_ = !Read<std::string>(*data, "id").empty();
    playing_ = Read<bool>(*data, "playing");
    previous_ = Read<bool>(*data, "previous");
    next_ = Read<bool>(*data, "next");
    art_ = Wide(Read<std::string>(*data, "art"));
    title_ = Wide(Read<std::string>(*data, "title"));
    const auto artist = Wide(Read<std::string>(*data, "artist"));
    media_.Update(active_, playing_, Read<bool>(*data, "finished"), previous_,
                  next_, title_, artist, Wide(Read<std::string>(*data, "album")));
    if (!artist.empty()) title_ += L"  ·  " + artist;
    const BOOL custom = active_ && graphics_ != 0;
    DwmSetWindowAttribute(window_, DWMWA_FORCE_ICONIC_REPRESENTATION, &custom, sizeof(custom));
    DwmSetWindowAttribute(window_, DWMWA_HAS_ICONIC_BITMAP, &custom, sizeof(custom));
    DwmInvalidateIconicBitmaps(window_);
    Refresh();
    result->Success();
  });
}

TaskbarPlayer::~TaskbarPlayer() {
  channel_->SetMethodCallHandler(nullptr);
  if (taskbar_) taskbar_->Release();
  for (auto icon : icons_) if (icon) DestroyIcon(icon);
  if (graphics_) Gdiplus::GdiplusShutdown(graphics_);
}

void TaskbarPlayer::Refresh() {
  if (!taskbar_) return;
  THUMBBUTTON buttons[3]{};
  for (int index = 0; index < 3; ++index) {
    auto& button = buttons[index];
    button.dwMask = THB_ICON | THB_TOOLTIP | THB_FLAGS;
    button.iId = kPrevious + index;
    button.hIcon = icons_[index == 0 ? 0 : index == 2 ? 3 : playing_ ? 2 : 1];
    const bool enabled = index == 1 || (index == 0 ? previous_ : next_);
    button.dwFlags = !active_ ? THBF_HIDDEN : enabled ? THBF_ENABLED : THBF_DISABLED;
    wcscpy_s(button.szTip, index == 0 ? L"上一曲" : index == 2 ? L"下一曲" : playing_ ? L"暂停" : L"播放");
  }
  if (added_) taskbar_->ThumbBarUpdateButtons(window_, 3, buttons);
  else added_ = SUCCEEDED(taskbar_->ThumbBarAddButtons(window_, 3, buttons));
  taskbar_->SetThumbnailTooltip(window_, active_ ? title_.c_str() : nullptr);
}

void TaskbarPlayer::Preview(int width, int height, bool live) {
  const int side = std::min({width, height, live ? 512 : 384});
  if (side <= 0 || !graphics_) return;
  Gdiplus::Bitmap image(side, side, PixelFormat32bppARGB);
  Gdiplus::Graphics graphics(&image);
  graphics.Clear(Gdiplus::Color(255, 37, 40, 48));
  graphics.SetInterpolationMode(Gdiplus::InterpolationModeHighQualityBicubic);
  bool drawn = false;
  if (!art_.empty()) {
    Gdiplus::Bitmap cover(art_.c_str());
    if (cover.GetLastStatus() == Gdiplus::Ok) {
      const int source = static_cast<int>(std::min(cover.GetWidth(), cover.GetHeight()));
      drawn = graphics.DrawImage(&cover, Gdiplus::Rect(0, 0, side, side),
          (static_cast<int>(cover.GetWidth()) - source) / 2, (static_cast<int>(cover.GetHeight()) - source) / 2,
          source, source, Gdiplus::UnitPixel) == Gdiplus::Ok;
    }
  }
  if (!drawn) {
    Gdiplus::Bitmap fallback(LoadIconW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON)));
    graphics.DrawImage(&fallback, side / 4, side / 4, side / 2, side / 2);
  }
  HBITMAP bitmap = nullptr;
  if (image.GetHBITMAP(Gdiplus::Color(255, 37, 40, 48), &bitmap) != Gdiplus::Ok) return;
  if (live) DwmSetIconicLivePreviewBitmap(window_, bitmap, nullptr, 0);
  else DwmSetIconicThumbnail(window_, bitmap, 0);
  DeleteObject(bitmap);
}

bool TaskbarPlayer::Control(MediaCommand command) {
  if (!active_) return false;
  const char* action;
  switch (command) {
    case MediaCommand::play: action = "play"; break;
    case MediaCommand::pause: action = "pause"; break;
    case MediaCommand::toggle: action = "toggle"; break;
    case MediaCommand::previous:
      if (!previous_) return false;
      action = "previous";
      break;
    case MediaCommand::next:
      if (!next_) return false;
      action = "next";
      break;
    default: return false;
  }
  channel_->InvokeMethod("control", std::make_unique<Value>(action));
  return true;
}

bool TaskbarPlayer::Handle(UINT message, WPARAM wparam, LPARAM lparam) {
  if (message == created_) {
    if (taskbar_) { taskbar_->Release(); taskbar_ = nullptr; }
    added_ = false;
    if (SUCCEEDED(CoCreateInstance(CLSID_TaskbarList, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&taskbar_)))) {
      if (SUCCEEDED(taskbar_->HrInit())) Refresh();
    }
    return true;
  }
  if (!active_) return false;
  if (message == kAoniaMediaCommand) {
    return media_.engaged() && Control(static_cast<MediaCommand>(wparam));
  }
  // When registered, let the shell dispatch to the active media session once.
  if (message == WM_APPCOMMAND && !media_.engaged()) {
    switch (GET_APPCOMMAND_LPARAM(lparam)) {
      case APPCOMMAND_MEDIA_PLAY: return Control(MediaCommand::play);
      case APPCOMMAND_MEDIA_PAUSE: return Control(MediaCommand::pause);
      case APPCOMMAND_MEDIA_PLAY_PAUSE: return Control(MediaCommand::toggle);
      case APPCOMMAND_MEDIA_PREVIOUSTRACK: return Control(MediaCommand::previous);
      case APPCOMMAND_MEDIA_NEXTTRACK: return Control(MediaCommand::next);
    }
  }
  if (message == WM_DWMSENDICONICTHUMBNAIL) { Preview(HIWORD(lparam), LOWORD(lparam), false); return true; }
  if (message == WM_DWMSENDICONICLIVEPREVIEWBITMAP) {
    RECT rect{}; GetClientRect(window_, &rect); Preview(rect.right, rect.bottom, true); return true;
  }
  if (message == WM_COMMAND && HIWORD(wparam) == THBN_CLICKED) {
    const auto id = LOWORD(wparam);
    if (id == kToggle) return Control(MediaCommand::toggle);
    if (id == kPrevious) return Control(MediaCommand::previous);
    if (id == kNext) return Control(MediaCommand::next);
  }
  return false;
}
