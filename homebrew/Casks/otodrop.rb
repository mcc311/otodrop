cask "otodrop" do
  version "1.1.0"
  sha256 "595ee4545220f28afa1d85113609469e273b2d8ff200e88317e0647b9cb8f50f"

  url "https://github.com/mcc311/otodrop/releases/download/v#{version}/OtoDrop.dmg"
  name "OtoDrop"
  desc "Menu bar app that saves online videos as MP3 or MP4"
  homepage "https://github.com/mcc311/otodrop"

  depends_on formula: "deno"
  depends_on formula: "yt-dlp"
  depends_on macos: :sonoma

  app "OtoDrop.app"

  uninstall quit: "io.github.mcc311.otodrop"

  zap trash: [
    "~/Library/Application Support/OtoDrop",
    "~/Library/Preferences/io.github.mcc311.otodrop.plist",
  ]
end
