cask "otodrop" do
  version "1.0.0"
  sha256 "8d3b8597eb36ee21b2eb4f375014150d6d7b5abdf577938f18ca82421ff7658c"

  url "https://github.com/mcc311/otodrop/releases/download/v#{version}/OtoDrop-#{version}.zip"
  name "OtoDrop"
  desc "Menu bar app that saves online videos as MP3 or MP4"
  homepage "https://github.com/mcc311/otodrop"

  depends_on formula: "deno"
  depends_on formula: "ffmpeg"
  depends_on formula: "yt-dlp"
  depends_on macos: :sonoma

  app "OtoDrop.app"

  uninstall quit: "io.github.mcc311.otodrop"

  zap trash: "~/Library/Preferences/io.github.mcc311.otodrop.plist"
end
