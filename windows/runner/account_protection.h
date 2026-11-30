#pragma once

#include <windows.h>
#include <dpapi.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

inline auto AccountProtection(flutter::BinaryMessenger* messenger) {
  using Value = flutter::EncodableValue;
  auto channel = std::make_unique<flutter::MethodChannel<Value>>(
      messenger, "aonia/account-protection", &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler([](const auto& call, auto result) {
    const bool seal = call.method_name() == "seal";
    if (!seal && call.method_name() != "open") { result->NotImplemented(); return; }
    const auto bytes = call.arguments() ? std::get_if<std::vector<uint8_t>>(call.arguments()) : nullptr;
    if (!bytes || bytes->empty() || bytes->size() > 1024 * 1024) {
      result->Error("invalid", "Invalid account data"); return;
    }
    DATA_BLOB input{static_cast<DWORD>(bytes->size()), const_cast<BYTE*>(bytes->data())}, output{};
    const BOOL ok = seal ? CryptProtectData(&input, L"Aonia", nullptr, nullptr, nullptr,
                                            CRYPTPROTECT_UI_FORBIDDEN, &output)
                         : CryptUnprotectData(&input, nullptr, nullptr, nullptr, nullptr,
                                              CRYPTPROTECT_UI_FORBIDDEN, &output);
    if (!ok) { result->Error("protection", "Windows account protection unavailable"); return; }
    result->Success(Value(std::vector<uint8_t>(output.pbData, output.pbData + output.cbData)));
    SecureZeroMemory(output.pbData, output.cbData);
    LocalFree(output.pbData);
  });
  return channel;
}
