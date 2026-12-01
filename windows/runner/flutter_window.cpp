#include "flutter_window.h"
#include "account_protection.h"
#include "recognition.h"

#include <optional>
#include <algorithm>
#include <commctrl.h>
#include <dwmapi.h>
#include <flutter/standard_method_codec.h>
#include <windowsx.h>

#include "flutter/generated_plugin_registrant.h"

namespace {
struct ParentWindow {
  DWORD pid;
  HWND window;
};

BOOL CALLBACK FindParentWindow(HWND window, LPARAM data) {
  auto parent = reinterpret_cast<ParentWindow*>(data);
  DWORD pid = 0;
  GetWindowThreadProcessId(window, &pid);
  if (pid != parent->pid || !IsWindowVisible(window) || GetWindow(window, GW_OWNER)) return TRUE;
  parent->window = window;
  return FALSE;
}

void PositionPlayer(HWND window, DWORD parent_pid) {
  ParentWindow parent{parent_pid, nullptr};
  EnumWindows(FindParentWindow, reinterpret_cast<LPARAM>(&parent));
  MONITORINFO monitor{sizeof(MONITORINFO)};
  GetMonitorInfo(MonitorFromWindow(parent.window, MONITOR_DEFAULTTOPRIMARY), &monitor);
  const RECT area = monitor.rcWork;
  RECT frame = area;
  if (parent.window && !IsIconic(parent.window)) GetWindowRect(parent.window, &frame);
  const auto dpi = GetDpiForWindow(parent.window ? parent.window : window);
  const LONG width = std::min<LONG>(area.right - area.left, MulDiv(416, dpi, 96));
  const LONG height = std::min<LONG>(area.bottom - area.top, MulDiv(324, dpi, 96));
  const LONG left = std::clamp((frame.left + frame.right - width) / 2, area.left, area.right - width);
  const LONG top = std::clamp((frame.top + frame.bottom - height) / 2, area.top, area.bottom - height);
  SetWindowPos(window, HWND_TOPMOST, left, top, width, height, SWP_NOACTIVATE);
}

LRESULT PlayerResizeEdge(HWND window, LPARAM location) {
  if (IsZoomed(window)) return HTCLIENT;
  RECT bounds{};
  GetWindowRect(window, &bounds);
  const LONG edge = MulDiv(6, GetDpiForWindow(window), 96);
  const LONG horizontal = GET_X_LPARAM(location), vertical = GET_Y_LPARAM(location);
  const bool left = horizontal < bounds.left + edge, right = horizontal >= bounds.right - edge;
  if (vertical < bounds.top + edge) return left ? HTTOPLEFT : right ? HTTOPRIGHT : HTTOP;
  if (vertical >= bounds.bottom - edge) return left ? HTBOTTOMLEFT : right ? HTBOTTOMRIGHT : HTBOTTOM;
  return left ? HTLEFT : right ? HTRIGHT : HTCLIENT;
}

LRESULT CALLBACK PlayerViewProc(HWND view, UINT message, WPARAM wparam, LPARAM lparam,
                                UINT_PTR subclass, DWORD_PTR floating) {
  if (message == WM_NCHITTEST) {
    const HWND parent = GetParent(view);
    const LRESULT edge = PlayerResizeEdge(parent, lparam);
    if (floating && edge != HTCLIENT) return HTTRANSPARENT;
    if (!floating && !IsZoomed(parent) && (GetWindowLongPtr(parent, GWL_STYLE) & WS_THICKFRAME) &&
        (edge == HTTOP || edge == HTTOPLEFT || edge == HTTOPRIGHT)) return HTTRANSPARENT;
  }
  if (message == WM_NCDESTROY) RemoveWindowSubclass(view, PlayerViewProc, subclass);
  return DefSubclassProc(view, message, wparam, lparam);
}
}

FlutterWindow::FlutterWindow(const flutter::DartProject& project, DWORD player_parent)
    : project_(project), player_parent_(player_parent) {}

FlutterWindow::~FlutterWindow() {}

void FlutterWindow::UpdatePlayerRegion(HWND window) {
  if (!player_corner_dip_ || IsIconic(window)) return;
  RECT bounds{};
  if (!GetWindowRect(window, &bounds)) return;
  const LONG width = bounds.right - bounds.left, height = bounds.bottom - bounds.top;
  if (width <= 0 || height <= 0) return;
  const int radius = IsZoomed(window) ? 0 : MulDiv(player_corner_dip_, GetDpiForWindow(window), 96);
  if (region_size_.cx == width && region_size_.cy == height && region_radius_ == radius) return;
  const auto region = radius ? CreateRoundRectRgn(0, 0, width + 1, height + 1, radius * 2, radius * 2) : nullptr;
  if (radius && !region) return;
  region_size_ = {width, height};
  region_radius_ = radius;
  if (!SetWindowRgn(window, region, IsWindowVisible(window))) {
    region_radius_ = -1;
    if (region) DeleteObject(region);
  }
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  SetWindowPos(GetHandle(), nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE |
               SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
  if (player_parent_) {
    const DWMNCRENDERINGPOLICY policy = DWMNCRP_DISABLED;
    DwmSetWindowAttribute(GetHandle(), DWMWA_NCRENDERING_POLICY, &policy, sizeof(policy));
    constexpr DWORD corner_preference_attribute = 33, border_color_attribute = 34;
    constexpr DWORD do_not_round = 1, no_border_color = 0xfffffffe;
    DwmSetWindowAttribute(GetHandle(), corner_preference_attribute, &do_not_round, sizeof(do_not_round));
    DwmSetWindowAttribute(GetHandle(), border_color_attribute, &no_border_color, sizeof(no_border_color));
    PositionPlayer(GetHandle(), player_parent_);
  }
  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  if (!player_parent_) {
    RegisterPlugins(flutter_controller_->engine());
    tray_ = std::make_unique<TrayIcon>(GetHandle());
    taskbar_player_ = std::make_unique<TaskbarPlayer>(GetHandle(), flutter_controller_->engine()->messenger());
    account_channel_ = AccountProtection(flutter_controller_->engine()->messenger());
    recognition_channel_ = RecognitionChannel(GetHandle(), flutter_controller_->engine()->messenger());
  }
  const HWND view = flutter_controller_->view()->GetNativeWindow();
  SetChildContent(view);
  SetWindowSubclass(view, PlayerViewProc, 1, player_parent_ != 0);
  window_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "aonia/window",
      &flutter::StandardMethodCodec::GetInstance());
  window_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    const auto window = GetHandle();
    const auto& name = call.method_name();
    if (name == "state") {
      result->Success(flutter::EncodableValue(fullscreen_ ? 2 : IsZoomed(window) ? 1 : 0));
      return;
    } else if (name == "minimize") {
      ShowWindow(window, SW_MINIMIZE);
    } else if (name == "maximize" && !fullscreen_) {
      ShowWindow(window, IsZoomed(window) ? SW_RESTORE : SW_MAXIMIZE);
    } else if (name == "showPlayer" && player_parent_ && call.arguments()) {
      const auto corner = std::get_if<int32_t>(call.arguments());
      if (!corner) {
        result->Error("corner", "Expected a corner radius in logical pixels");
        return;
      }
      player_corner_dip_ = std::clamp<int>(*corner, 1, 96);
      UpdatePlayerRegion(window);
      ShowWindow(window, SW_SHOWNOACTIVATE);
    } else if (name == "allowDock" && player_parent_) {
      AllowSetForegroundWindow(player_parent_);
    } else if (name == "raise") {
      if (tray_) tray_->Restore();
      else {
        if (IsIconic(window)) ShowWindow(window, SW_RESTORE);
        SetForegroundWindow(window);
      }
    } else if ((name == "drag" || (name == "resize" && player_parent_)) && !fullscreen_) {
      ReleaseCapture();
      POINT cursor;
      GetCursorPos(&cursor);
      PostMessage(window, WM_NCLBUTTONDOWN, name == "resize" ? HTBOTTOMLEFT : HTCAPTION, MAKELPARAM(cursor.x, cursor.y));
    } else if (name == "close") {
      PostMessage(window, WM_CLOSE, 0, 0);
    } else if (name == "quit" && tray_) {
      tray_->Quit();
    } else if (name == "fullscreen" && call.arguments()) {
      const auto value = std::get_if<bool>(call.arguments());
      if (value && *value != fullscreen_) {
        fullscreen_ = *value;
        if (fullscreen_) {
          GetWindowPlacement(window, &placement_);
          stored_style_ = GetWindowLongPtr(window, GWL_STYLE);
          MONITORINFO monitor{sizeof(MONITORINFO)};
          GetMonitorInfo(MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &monitor);
          const auto& rect = monitor.rcMonitor;
          SetWindowLongPtr(window, GWL_STYLE, stored_style_ & ~WS_OVERLAPPEDWINDOW);
          SetWindowPos(window, HWND_TOP, rect.left, rect.top, rect.right - rect.left,
                       rect.bottom - rect.top, SWP_FRAMECHANGED | SWP_NOOWNERZORDER);
        } else {
          SetWindowLongPtr(window, GWL_STYLE, stored_style_);
          SetWindowPlacement(window, &placement_);
          SetWindowPos(window, nullptr, 0, 0, 0, 0, SWP_FRAMECHANGED | SWP_NOMOVE |
                       SWP_NOSIZE | SWP_NOZORDER | SWP_NOOWNERZORDER);
        }
      }
    } else {
      result->NotImplemented();
      return;
    }
    result->Success();
  });

  if (!player_parent_) flutter_controller_->engine()->SetNextFrameCallback([this]() { Show(); });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  tray_.reset();
  if (recognition_channel_) recognition_channel_->SetMethodCallHandler(nullptr);
  recognition_channel_.reset();
  taskbar_player_.reset();
  account_channel_.reset();
  window_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (tray_ && tray_->Handle(message, wparam, lparam)) return 0;
  if (taskbar_player_ && taskbar_player_->Handle(message, wparam, lparam)) return 0;
  if (player_parent_) {
    if (message == WM_NCCALCSIZE) return 0;
    if (message == WM_NCHITTEST) return PlayerResizeEdge(hwnd, lparam);
    if (message == WM_SIZE || message == WM_DPICHANGED) UpdatePlayerRegion(hwnd);
  }
  if (player_parent_ && message == WM_GETMINMAXINFO) {
    const auto dpi = GetDpiForWindow(hwnd);
    auto limits = reinterpret_cast<MINMAXINFO*>(lparam);
    limits->ptMinTrackSize = {MulDiv(326, dpi, 96), MulDiv(216, dpi, 96)};
    return 0;
  }
  if (message == WM_NCCALCSIZE && wparam) {
    auto params = reinterpret_cast<NCCALCSIZE_PARAMS*>(lparam);
    const LONG top = params->rgrc[0].top;
    DefWindowProc(hwnd, message, wparam, lparam);
    if (fullscreen_) {
      params->rgrc[0].top = top;
    } else {
      const UINT dpi = GetDpiForWindow(hwnd);
      const int resize_edge = GetSystemMetricsForDpi(SM_CYSIZEFRAME, dpi) +
                              GetSystemMetricsForDpi(SM_CXPADDEDBORDER, dpi);
      params->rgrc[0].top = top + (IsZoomed(hwnd) ? resize_edge : 0);
    }
    return 0;
  }
  if (message == WM_NCHITTEST && !fullscreen_ && !IsZoomed(hwnd)) {
    RECT bounds;
    GetWindowRect(hwnd, &bounds);
    const int edge = MulDiv(8, GetDpiForWindow(hwnd), 96);
    const int horizontal = GET_X_LPARAM(lparam), vertical = GET_Y_LPARAM(lparam);
    if (vertical >= bounds.top && vertical < bounds.top + edge) {
      return horizontal < bounds.left + edge ? HTTOPLEFT :
             horizontal >= bounds.right - edge ? HTTOPRIGHT : HTTOP;
    }
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      if (flutter_controller_ && flutter_controller_->engine()) flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
