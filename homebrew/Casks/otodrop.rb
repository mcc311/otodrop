cask "otodrop" do
  version "1.2.0"
  sha256 "56669d7bef49cf95aa144bb985b6148ce99fe70b60781c446e97629ba4dfd920"

  url "https://github.com/mcc311/otodrop/releases/download/v#{version}/OtoDrop.dmg"
  name "OtoDrop"
  desc "Menu bar app that saves online videos as MP3 or MP4"
  homepage "https://otodrop.mcc311.me/"

  depends_on macos: :sonoma

  app "OtoDrop.app"

  uninstall quit: "io.github.mcc311.otodrop"

  zap trash: [
    "~/Library/Application Support/OtoDrop",
    "~/Library/Preferences/io.github.mcc311.otodrop.plist",
  ]
end
