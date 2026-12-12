import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Meminfo.js" as Meminfo

// Memory in use, read from /proc/meminfo.
//
// Used is MemTotal minus MemAvailable, the share new programs cannot have.
// The file is parsed to numbers before anything is drawn, and those numbers
// are formatted here, so a line from the file never reaches a text label.
// The card opens on left click. The read repeats every 2 seconds while the
// widget is on screen, and stops when a fullscreen window covers the bar.
BarWidget {
  id: root
  moduleName: "io.github.padrosum.memory"
  // The bar only reports fullscreen coverage to a third-party widget that asks.
  readonly property bool acceptsUnderFullscreen: true
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // KiB. Negative used means "no reading yet", which --set can stand in for.
  property int usedKib: -1
  property int totalKib: 0
  property int availableKib: 0
  property int swapUsedKib: 0
  property int swapTotalKib: 0
  // The preview sets this false so a sample reading stays on screen.
  property bool followMeminfo: true
  property bool popupOpen: false

  readonly property bool hasReading: totalKib > 0 && usedKib >= 0
  readonly property int percent: {
    if (!hasReading) return 0
    var value = Math.round(usedKib * 100 / totalKib)
    if (value < 0) return 0
    if (value > 100) return 100
    return value
  }
  // "ok" under 75, "warm" from 75, "high" from 90, "unknown" with no reading.
  readonly property string pressure: !hasReading ? "unknown"
    : percent >= 90 ? "high"
    : percent >= 75 ? "warm"
    : "ok"

  readonly property string memoryGlyph: "\u{F035B}" // md-memory

  readonly property color pressureColor: pressure === "high" ? Commons.Color.urgent
    : pressure === "warm" ? Commons.Color.warning
    : Commons.Color.accent

  function close() { popupOpen = false }

  function formatKib(kib) {
    var value = Number(kib)
    if (!isFinite(value) || value < 0) return strings.t("percent.unknown")
    var units = ["KiB", "MiB", "GiB", "TiB"]
    var unit = 0
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024
      unit++
    }
    var decimals = (unit === 0 || value >= 100) ? 0 : 1
    return Commons.I18n.formatNumber(value, decimals) + "\u00a0" + units[unit]
  }

  function applyMeminfo() {
    if (!followMeminfo) return
    var parsed = Meminfo.reading(memFile.text())
    if (!parsed) return
    totalKib = parsed.totalKib
    usedKib = parsed.usedKib
    availableKib = parsed.availableKib
    swapTotalKib = parsed.swapTotalKib
    swapUsedKib = parsed.swapUsedKib
  }

  FileView {
    id: memFile
    path: "/proc/meminfo"
    blockLoading: true
    watchChanges: false
    printErrors: false
    onLoaded: root.applyMeminfo()
    onTextChanged: root.applyMeminfo()
  }

  Timer {
    interval: 2000
    repeat: true
    running: root.visible && !root.underFullscreen
    onTriggered: memFile.reload()
  }

  onUnderFullscreenChanged: if (!underFullscreen && visible) memFile.reload()
  onVisibleChanged: if (visible && !underFullscreen) memFile.reload()

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string percentText: {
    var _language = Commons.I18n.language
    if (!hasReading) return strings.t("percent.unknown")
    return strings.t("percent").arg(Commons.I18n.formatNumber(percent))
  }
  readonly property string usedText: {
    var _language = Commons.I18n.language
    return hasReading ? formatKib(usedKib) : strings.t("percent.unknown")
  }
  readonly property string availableText: {
    var _language = Commons.I18n.language
    return hasReading ? formatKib(availableKib) : strings.t("percent.unknown")
  }
  readonly property string totalText: {
    var _language = Commons.I18n.language
    return hasReading ? formatKib(totalKib) : strings.t("percent.unknown")
  }
  readonly property string swapText: {
    var _language = Commons.I18n.language
    if (swapTotalKib <= 0) return ""
    return strings.t("swap.value").arg(formatKib(swapUsedKib)).arg(formatKib(swapTotalKib))
  }

  component FactRow: Item {
    id: fact
    required property string label
    required property string value
    width: parent.width
    implicitHeight: factLabel.implicitHeight

    Text {
      id: factLabel
      textFormat: Text.PlainText
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: fact.label
      color: Commons.Color.popups.text
      opacity: 0.65
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }

    Text {
      textFormat: Text.PlainText
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: Math.max(0, parent.width - factLabel.implicitWidth - Style.space(12))
      horizontalAlignment: Text.AlignRight
      elide: Text.ElideRight
      text: fact.value
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    centerFigures: !root.vertical
    // A side bar is one icon wide, so the percent stays in the tooltip there.
    text: root.vertical ? root.memoryGlyph : (root.memoryGlyph + " " + root.percentText)
    active: root.pressure === "high"
    foreground: root.pressure === "warm" ? Commons.Color.warning
      : (root.bar ? root.bar.barForeground : Commons.Color.foreground)
    dimmed: !root.hasReading
    tooltipText: root.hasReading
      ? strings.t("tooltip").arg(root.percentText).arg(root.usedText).arg(root.totalText)
      : strings.t("tooltip.unknown")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.popupOpen = !root.popupOpen
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(280))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      Row {
        spacing: Style.space(10)
        width: parent.width

        Text {
          id: bigIcon
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          text: root.memoryGlyph
          color: root.hasReading ? root.pressureColor : Commons.Color.popups.text
          opacity: root.hasReading ? 1 : 0.55
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.displayLarge
        }

        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(2)
          width: parent.width - bigIcon.width - Style.space(10)

          Text {
            textFormat: Text.PlainText
            text: strings.t("title")
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }

          Text {
            textFormat: Text.PlainText
            text: root.hasReading ? root.percentText : strings.t("unavailable")
            color: root.hasReading ? root.pressureColor : Commons.Color.popups.text
            opacity: root.hasReading ? 1 : 0.7
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
        }
      }

      Rectangle {
        id: track
        width: parent.width
        height: Style.space(8)
        radius: height / 2
        color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.16)

        Rectangle {
          width: track.width * (root.hasReading ? root.percent / 100 : 0)
          height: parent.height
          radius: height / 2
          color: root.hasReading ? root.pressureColor : "transparent"

          Behavior on width {
            NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
          }
        }
      }

      Column {
        width: parent.width
        spacing: Style.space(4)
        visible: root.hasReading

        FactRow { label: strings.t("inUse"); value: root.usedText }
        FactRow { label: strings.t("available"); value: root.availableText }
        FactRow { label: strings.t("total"); value: root.totalText }
        FactRow {
          visible: root.swapTotalKib > 0
          label: strings.t("swap")
          value: root.swapText
        }
      }

      Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.Wrap
        text: strings.t("hint")
        color: Commons.Color.popups.text
        opacity: 0.55
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }
}
