#include "media_session.h"

#include <roapi.h>
#include <SystemMediaTransportControlsInterop.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Media.h>

namespace media = winrt::Windows::Media;

struct SystemMediaSession::State {
  media::SystemMediaTransportControls controls{nullptr};
  media::SystemMediaTransportControls::ButtonPressed_revoker buttons;
  bool engaged = false;
  std::wstring title, artist, album;
};

SystemMediaSession::SystemMediaSession(HWND window) {
  initialized_ = SUCCEEDED(RoInitialize(RO_INIT_SINGLETHREADED));
  if (!initialized_) return;
  try {
    auto state = std::make_unique<State>();
    auto interop = winrt::get_activation_factory<
        media::SystemMediaTransportControls, ISystemMediaTransportControlsInterop>();
    winrt::check_hresult(interop->GetForWindow(
        window, winrt::guid_of<media::SystemMediaTransportControls>(),
        winrt::put_abi(state->controls)));
    state->controls.IsEnabled(false);
    // SMTC can call back off the Flutter platform thread.
    state->buttons = state->controls.ButtonPressed(
        winrt::auto_revoke, [window](const auto&, const auto& args) {
          MediaCommand command;
          switch (args.Button()) {
            case media::SystemMediaTransportControlsButton::Play:
              command = MediaCommand::play;
              break;
            case media::SystemMediaTransportControlsButton::Pause:
              command = MediaCommand::pause;
              break;
            case media::SystemMediaTransportControlsButton::Previous:
              command = MediaCommand::previous;
              break;
            case media::SystemMediaTransportControlsButton::Next:
              command = MediaCommand::next;
              break;
            default:
              return;
          }
          PostMessageW(window, kAoniaMediaCommand, static_cast<WPARAM>(command), 0);
        });
    state_ = std::move(state);
  } catch (const winrt::hresult_error&) {
    // Older or restricted Windows sessions still have the taskbar transport.
  }
}

SystemMediaSession::~SystemMediaSession() {
  if (state_) {
    state_->buttons.revoke();
    try { state_->controls.IsEnabled(false); } catch (const winrt::hresult_error&) {}
    state_.reset();
  }
  if (initialized_) RoUninitialize();
}

bool SystemMediaSession::engaged() const { return state_ && state_->engaged; }

void SystemMediaSession::Update(
    bool active, bool playing, bool finished, bool previous, bool next,
    const std::wstring& title, const std::wstring& artist,
    const std::wstring& album) {
  if (!state_) return;
  auto& state = *state_;
  const auto& controls = state.controls;
  try {
    if (!active) {
      if (state.engaged) {
        controls.PlaybackStatus(media::MediaPlaybackStatus::Closed);
        controls.IsEnabled(false);
        state.engaged = false;
        controls.DisplayUpdater().ClearAll();
      }
      return;
    }
    if (!playing && !state.engaged) return;
    controls.IsPlayEnabled(true);
    controls.IsPauseEnabled(true);
    controls.IsPreviousEnabled(previous);
    controls.IsNextEnabled(next);
    controls.PlaybackStatus(playing ? media::MediaPlaybackStatus::Playing :
        finished ? media::MediaPlaybackStatus::Stopped : media::MediaPlaybackStatus::Paused);
    if (!state.engaged || state.title != title || state.artist != artist ||
        state.album != album) {
      auto display = controls.DisplayUpdater();
      display.Type(media::MediaPlaybackType::Music);
      auto music = display.MusicProperties();
      music.Title(title);
      music.Artist(artist);
      music.AlbumTitle(album);
      display.Update();
      state.title = title;
      state.artist = artist;
      state.album = album;
    }
    if (!state.engaged) {
      controls.IsEnabled(true);
      state.engaged = true;
    }
  } catch (const winrt::hresult_error&) {
    // OS media controls must not interrupt playback or the taskbar preview.
  }
}
