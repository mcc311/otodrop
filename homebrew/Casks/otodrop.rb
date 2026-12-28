cask "otodrop" do
  version "1.3.0"
  sha256 "11227f26e98c1dd65800eebf1a1a96abafe033a94831de84c20df21e5de80ff8"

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
    "~/Library/Preferences/io.github.mcc311.otodrop.plist",
  ]
end
