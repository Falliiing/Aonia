#pragma once
#include <windows.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <memory>

std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> RecognitionChannel(HWND window, flutter::BinaryMessenger* messenger);
