#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <charconv>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  auto arguments = GetCommandLineArguments();
  DWORD player_parent = 0;
  if (!arguments.empty() && arguments.front() == "--aonia-floating-player") {
    if (arguments.size() != 2) return EXIT_FAILURE;
    const auto& parent = arguments.back();
    const auto end = parent.data() + parent.size();
    const auto parsed = std::from_chars(parent.data(), end, player_parent);
    if (parsed.ec != std::errc{} || parsed.ptr != end || !player_parent) return EXIT_FAILURE;
  }
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!player_parent && !::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  if (player_parent) {
    project.set_dart_entrypoint("floatingMain");
  } else {
    project.set_dart_entrypoint_arguments(std::move(arguments));
  }

  FlutterWindow window(project, player_parent);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(player_parent ? 560 : 1280, player_parent ? 212 : 720);
  if (!window.Create(player_parent ? L"Aonia Player" : L"aonia", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
