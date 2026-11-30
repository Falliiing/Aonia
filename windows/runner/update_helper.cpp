#include <windows.h>
#include <shellapi.h>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

namespace fs = std::filesystem;

namespace {
bool Linked(const fs::path& path) {
  const auto attributes = GetFileAttributesW(path.c_str());
  return attributes != INVALID_FILE_ATTRIBUTES && (attributes & FILE_ATTRIBUTE_REPARSE_POINT);
}

bool Under(const fs::path& root, const fs::path& path) {
  auto current = path;
  while (current != root) {
    if (Linked(current) || current.empty() || current == current.parent_path()) return false;
    current = current.parent_path();
  }
  return !Linked(root);
}

std::wstring Version(const fs::path& exe, ULONGLONG& numeric) {
  DWORD ignored = 0;
  std::vector<BYTE> data(GetFileVersionInfoSizeW(exe.c_str(), &ignored));
  if (data.empty() || !GetFileVersionInfoW(exe.c_str(), 0, static_cast<DWORD>(data.size()), data.data())) return {};
  VS_FIXEDFILEINFO* info = nullptr;
  UINT size = 0;
  if (!VerQueryValueW(data.data(), L"\\", reinterpret_cast<void**>(&info), &size) || size < sizeof(*info)) return {};
  numeric = (static_cast<ULONGLONG>(info->dwFileVersionMS) << 32) | info->dwFileVersionLS;
  return std::to_wstring(HIWORD(info->dwFileVersionMS)) + L"." + std::to_wstring(LOWORD(info->dwFileVersionMS)) + L"." + std::to_wstring(HIWORD(info->dwFileVersionLS));
}

bool Rename(const fs::path& from, const fs::path& to) {
  for (int tries = 0; tries < 25; ++tries) {
    if (MoveFileExW(from.c_str(), to.c_str(), MOVEFILE_WRITE_THROUGH)) return true;
    const auto error = GetLastError();
    if (error != ERROR_SHARING_VIOLATION && error != ERROR_ACCESS_DENIED) break;
    Sleep(120);
  }
  return false;
}

bool Start(const fs::path& exe) {
  std::wstring command = L"\"" + exe.wstring() + L"\"";
  STARTUPINFOW startup{sizeof(startup)};
  PROCESS_INFORMATION process{};
  if (!CreateProcessW(exe.c_str(), command.data(), nullptr, nullptr, FALSE, 0, nullptr, exe.parent_path().c_str(), &startup, &process)) return false;
  CloseHandle(process.hThread);
  CloseHandle(process.hProcess);
  return true;
}

struct Change { fs::path relative; bool old = false; bool installed = false; };

int Run(DWORD parent_pid, const std::wstring& expected) {
  wchar_t module[MAX_PATH * 4]{};
  if (!GetModuleFileNameW(nullptr, module, ARRAYSIZE(module))) return 1;
  const auto stage = fs::path(module).parent_path(), root = stage.parent_path();
  if (stage.filename().wstring().rfind(L".aonia-update-", 0) != 0 || Linked(stage) || root == root.root_path() || Linked(root)) return 1;
  const auto exe = root / L"aonia.exe", payload = stage / L"payload", backup = stage / L"backup";
  ULONGLONG previous = 0, next = 0;
  if (Version(exe, previous).empty() || Version(payload / L"aonia.exe", next) != expected || next <= previous || Linked(payload) || fs::exists(backup)) return 1;
  const auto parent = OpenProcess(SYNCHRONIZE | PROCESS_QUERY_LIMITED_INFORMATION, FALSE, parent_pid);
  if (!parent) return 1;
  wchar_t parent_image[ARRAYSIZE(module)]{};
  DWORD length = ARRAYSIZE(parent_image);
  if (!QueryFullProcessImageNameW(parent, 0, parent_image, &length) || !fs::equivalent(parent_image, exe)) { CloseHandle(parent); return 1; }
  std::vector<Change> changes;
  for (const auto& entry : fs::recursive_directory_iterator(payload)) {
    if (Linked(entry.path())) { CloseHandle(parent); return 1; }
    if (!entry.is_regular_file()) continue;
    const auto relative = entry.path().lexically_relative(payload);
    if (!Under(root, root / relative)) { CloseHandle(parent); return 1; }
    changes.push_back({relative});
  }
  fs::create_directory(backup);
  std::ofstream(stage / L"ready").put('1');
  const auto wait = WaitForSingleObject(parent, 60000);
  CloseHandle(parent);
  if (wait != WAIT_OBJECT_0) return 1;
  bool ok = true;
  try {
    for (auto& change : changes) {
      const auto dest = root / change.relative, saved = backup / change.relative;
      if (!Under(root, dest)) { ok = false; break; }
      fs::create_directories(dest.parent_path());
      if (fs::exists(dest)) {
        if (!fs::is_regular_file(dest)) { ok = false; break; }
        fs::create_directories(saved.parent_path());
        if (!Rename(dest, saved)) { ok = false; break; }
        change.old = true;
      }
      if (!Rename(payload / change.relative, dest)) { ok = false; break; }
      change.installed = true;
    }
    if (ok) ok = Start(exe);
  } catch (const fs::filesystem_error&) { ok = false; }
  if (!ok) {
    bool restored = true;
    for (auto iter = changes.rbegin(); iter != changes.rend(); ++iter) {
      const auto dest = root / iter->relative;
      if (iter->installed && !Rename(dest, payload / iter->relative)) restored = false;
      if (iter->old && !Rename(backup / iter->relative, dest)) restored = false;
    }
    MessageBoxW(nullptr, restored ? L"更新未完成，已恢复原版本。请关闭其他 Aonia 窗口后重试。" : L"无法完全恢复原版本。原文件保留在安装目录的更新备份中。", L"Aonia", MB_OK | MB_ICONWARNING);
    if (restored) Start(exe);
    else return 1;
  }
  std::error_code ignored;
  fs::remove_all(backup, ignored);
  fs::remove_all(payload, ignored);
  std::ofstream(stage / L"finished").put('1');
  return ok ? 0 : 1;
}
}

int APIENTRY wWinMain(HINSTANCE, HINSTANCE, wchar_t*, int) {
  int count = 0;
  auto args = CommandLineToArgvW(GetCommandLineW(), &count);
  if (!args || count != 3) return 1;
  wchar_t* tail = nullptr;
  const auto pid = wcstoul(args[1], &tail, 10);
  const bool valid = pid && tail && !*tail;
  const std::wstring expected(args[2]);
  LocalFree(args);
  try { return valid ? Run(pid, expected) : 1; } catch (...) { return 1; }
}
