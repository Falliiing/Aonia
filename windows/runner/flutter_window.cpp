#include "flutter_window.h"
#include "account_protection.h"

#include <optional>
#include <algorithm>
#include <flutter/standard_method_codec.h>
#include <windowsx.h>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project, FlutterWindow* owner)
    : project_(project), owner_(owner) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  SetWindowPos(GetHandle(), nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE |
               SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  if (!owner_) {
    RegisterPlugins(flutter_controller_->engine());
    account_channel_ = AccountProtection(flutter_controller_->engine()->messenger());
  }
  using Value = flutter::EncodableValue;
  player_channel_ = std::make_unique<flutter::MethodChannel<Value>>(
      flutter_controller_->engine()->messenger(), "aonia/floating-player", &flutter::StandardMethodCodec::GetInstance());
  player_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    const auto& name = call.method_name();
    if (!owner_ && name == "open") {
      if (!floating_ || !floating_->GetHandle()) {
        auto satellite = project_;
        satellite.set_dart_entrypoint("floatingMain");
        floating_ = std::make_unique<FlutterWindow>(satellite, this);
        if (!floating_->Create(L"Aonia Player", Point(0, 0), Size(468, 256))) {
          floating_.reset(); result->Error("window", "Cannot open floating player"); return;
        }
        MONITORINFO monitor{sizeof(MONITORINFO)};
        GetMonitorInfo(MonitorFromWindow(GetHandle(), MONITOR_DEFAULTTONEAREST), &monitor);
        const RECT area = monitor.rcWork;
        RECT main_frame;
        GetWindowRect(GetHandle(), &main_frame);
        const auto dpi = GetDpiForWindow(GetHandle());
        const LONG width = std::min<LONG>(area.right - area.left, MulDiv(468, dpi, 96));
        const LONG height = std::min<LONG>(area.bottom - area.top, MulDiv(256, dpi, 96));
        const LONG left = std::clamp((main_frame.left + main_frame.right - width) / 2, area.left, area.right - width);
        const LONG top = std::clamp((main_frame.top + main_frame.bottom - height) / 2, area.top, area.bottom - height);
        SetWindowPos(floating_->GetHandle(), HWND_TOPMOST, left, top, width, height, SWP_NOACTIVATE);
      } else {
        ShowWindow(floating_->GetHandle(), SW_RESTORE);
        SetForegroundWindow(floating_->GetHandle());
        player_channel_->InvokeMethod("ready", nullptr);
      }
      result->Success(Value(true)); return;
    } else if (!owner_ && name == "publish" && call.arguments()) {
      player_state_ = *call.arguments();
      if (floating_ && floating_->player_channel_) {
        floating_->player_channel_->InvokeMethod("state", std::make_unique<Value>(player_state_));
      }
    } else if (owner_ && name == "read") {
      result->Success(owner_->player_state_); return;
    } else if (owner_ && name == "ready") {
      if (owner_->player_channel_) owner_->player_channel_->InvokeMethod("ready", nullptr);
    } else if (owner_ && name == "control" && call.arguments()) {
      if (owner_->player_channel_) owner_->player_channel_->InvokeMethod("control", std::make_unique<Value>(*call.arguments()));
    } else if (owner_ && (name == "dock" || name == "close")) {
      if (name == "dock") {
        if (IsIconic(owner_->GetHandle())) ShowWindow(owner_->GetHandle(), SW_RESTORE);
        SetForegroundWindow(owner_->GetHandle());
        if (owner_->player_channel_) owner_->player_channel_->InvokeMethod("dock", nullptr);
      }
      PostMessage(GetHandle(), WM_CLOSE, 0, 0);
    } else if (owner_ && (name == "drag" || name == "resize")) {
      POINT cursor;
      GetCursorPos(&cursor);
      ReleaseCapture();
      PostMessage(GetHandle(), WM_NCLBUTTONDOWN, name == "drag" ? HTCAPTION : HTBOTTOMLEFT, MAKELPARAM(cursor.x, cursor.y));
    } else {
      result->NotImplemented(); return;
    }
    result->Success();
  });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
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
    } else if (name == "drag" && !fullscreen_) {
      ReleaseCapture();
      POINT cursor;
      GetCursorPos(&cursor);
      PostMessage(window, WM_NCLBUTTONDOWN, HTCAPTION, MAKELPARAM(cursor.x, cursor.y));
    } else if (name == "close") {
      PostMessage(window, WM_CLOSE, 0, 0);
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

  flutter_controller_->engine()->SetNextFrameCallback([this]() {
    if (owner_) ShowWindow(GetHandle(), SW_SHOWNOACTIVATE);
    else Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  floating_.reset();
  if (owner_ && player_channel_ && owner_->player_channel_) owner_->player_channel_->InvokeMethod("closed", nullptr);
  player_channel_.reset();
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
  if (owner_ && message == WM_GETMINMAXINFO) {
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
      params->rgrc[0].top = top + (IsZoomed(hwnd) ? resize_edge : MulDiv(4, dpi, 96));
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
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
