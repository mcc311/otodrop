cask "otodrop" do
  version "1.3.3"
  sha256 "087ea5e65e2a05b51c3e57814f9c9c8461fad9c912cf88ba799e3212effecb0e"

  url "https://github.com/mcc311/otodrop/releases/download/v#{version}/OtoDrop.dmg"
  name "OtoDrop"
  desc "Menu bar app that saves online videos as MP3 or MP4"
  homepage "https://otodrop.mcc311.me/"

  auto_updates true
  depends_on macos: :sonoma

  app "OtoDrop.app"

  uninstall quit: "io.github.mcc311.otodrop"

  zap trash: [
    "~/Library/Application Support/OtoDrop",
    "~/Library/Caches/io.github.mcc311.otodrop",
    "~/Library/HTTPStorages/io.github.mcc311.otodrop",
    "~/Library/HTTPStorages/io.github.mcc311.otodrop.binarycookies",
    "~/Library/Preferences/io.github.mcc311.otodrop.plist",
  ]
end
