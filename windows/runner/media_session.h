#pragma once

#include <windows.h>
#include <memory>
#include <string>

enum class MediaCommand : WPARAM { play = 1, pause, toggle, previous, next };
inline constexpr UINT kAoniaMediaCommand = WM_APP + 75;

class SystemMediaSession {
 public:
  explicit SystemMediaSession(HWND window);
  ~SystemMediaSession();
  void Update(bool active, bool playing, bool finished, bool previous,
              bool next, const std::wstring& title, const std::wstring& artist,
              const std::wstring& album);
  bool engaged() const;

 private:
  struct State;
  bool initialized_ = false;
  std::unique_ptr<State> state_;
};
