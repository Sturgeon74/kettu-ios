import KettuKit
import SwiftUI

/// The desktop's project icon in the iPad sidebar, with the kit's default project folder.
struct ProjectSidebarIcon: View {
  let icon: ProjectIcon?
  let scratch: Bool

  var body: some View {
    let size = Typography.iconSpace(16)
    Group {
      if scratch {
        Image(icon: .dashed).foregroundStyle(Palette.ink3)
      } else if let icon, icon.kind == "icon" {
        glyph(icon.value).foregroundStyle(tint(icon.color))
      } else if let icon, icon.kind == "emoji", icon.value.count == 1 {
        Text(verbatim: icon.value)
          .font(Typography.icon(14))
          .fixedSize()
      } else {
        ProjectFolderMark(size: size)
      }
    }
    .font(Typography.icon(16))
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }

  /// Match the host's glyphs with Kettu assets where available and native line symbols otherwise.
  private func glyph(_ name: String) -> Image {
    switch name {
    case "code": Image(icon: .code)
    case "terminal": Image(icon: .terminal)
    case "git-branch": Image(icon: .branch)
    case "bug": Image(icon: .bug)
    case "wrench": Image(icon: .build)
    case "settings": Image(icon: .settings)
    case "globe": Image(icon: .globe)
    case "server": Image(icon: .server)
    case "database": Image(icon: .database)
    case "cloud": Image(icon: .cloud)
    case "cpu": Image(icon: .cpu)
    case "smartphone": Image(icon: .phone)
    case "laptop": Image(icon: .laptop)
    case "sparkles": Image(icon: .sparkles)
    case "brain": Image(icon: .brain)
    case "robot": Image(icon: .robot)
    case "flask": Image(icon: .test)
    case "rocket": Image(icon: .rocket)
    case "bolt": Image(icon: .bolt)
    case "palette": Image(icon: .paint)
    case "layers": Image(icon: .layers)
    case "cube": Image(systemName: "cube")
    case "package": Image(icon: .package)
    case "file": Image(icon: .file)
    case "book": Image(icon: .bookOpen)
    case "notebook": Image(icon: .note)
    case "briefcase": Image(systemName: "briefcase")
    case "chart": Image(icon: .chart)
    case "shield": Image(icon: .shield)
    case "lock": Image(icon: .lock)
    case "compass": Image(systemName: "safari")
    case "home": Image(icon: .home)
    case "star": Image(icon: .star)
    case "heart": Image(systemName: "heart")
    case "flame": Image(systemName: "flame")
    case "bulb": Image(icon: .idea)
    case "coffee": Image(systemName: "cup.and.saucer")
    case "gamepad": Image(systemName: "gamecontroller")
    case "music": Image(systemName: "music.note")
    case "camera": Image(icon: .camera)
    case "bookmark": Image(icon: .bookmark)
    default: Image(icon: .folder)
    }
  }

  /// The light and dark values of the desktop's project icon tokens.
  private func tint(_ name: String?) -> Color {
    switch name {
    case "red": Color(light: 0xCF4237, dark: 0xF07B72)
    case "orange": Color(light: 0xD45E16, dark: 0xF5904C)
    case "yellow": Color(light: 0xB07908, dark: 0xE6B84C)
    case "green": Color(light: 0x2A854E, dark: 0x5CC185)
    case "blue": Color(light: 0x246FD1, dark: 0x68A6F8)
    case "purple": Color(light: 0x7A56C4, dark: 0xA98BE8)
    case "pink": Color(light: 0xC44474, dark: 0xEB7CA4)
    case "slate": Color(light: 0x626D7C, dark: 0x9AA4B2)
    default: Palette.ink2
    }
  }
}
