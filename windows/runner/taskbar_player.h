#pragma once

#include <windows.h>
#include <shobjidl.h>
#include <flutter/method_channel.h>
#include <flutter/encodable_value.h>
#include <memory>
#include <string>

class TaskbarPlayer {
 public:
  TaskbarPlayer(HWND window, flutter::BinaryMessenger* messenger);
  ~TaskbarPlayer();
  bool Handle(UINT message, WPARAM wparam, LPARAM lparam);
 private:
  void Refresh();
  void Preview(int width, int height, bool live);
  HWND window_;
  UINT created_;
  ULONG_PTR graphics_ = 0;
  ITaskbarList3* taskbar_ = nullptr;
  HICON icons_[4]{};
  bool added_ = false, active_ = false, playing_ = false, previous_ = false, next_ = false;
  std::wstring art_, title_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};
