# ATLAS 3.O continuous audio automation
# Place only original or properly licensed MP3/OGG files in ./audio.
# The playlist reloads when files are added while the service is running.
settings.log.stdout := true
settings.log.level := 3

music = playlist(
  id="atlas_library",
  mode="random",
  reload_mode="watch",
  "/radio/audio"
)

radio = fallback(track_sensitive=false, [music, blank()])
output.icecast(
  %mp3(bitrate=128, stereo=true),
  host="icecast",
  port=8000,
  password=environment.get("ICECAST_SOURCE_PASSWORD", "CHANGE_THIS_SOURCE_PASSWORD"),
  mount="/atlas.mp3",
  name="ATLAS 3.O Radio",
  description="Original ATLAS 3.O audio programming",
  genre="Talk and Music",
  radio
)
