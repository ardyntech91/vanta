/* Vanta installer slideshow.
 * Based on the Debian Calamares slideshow (GPL-3.0-or-later).
 */
import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    Timer {
        interval: 20000
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Image {
            id: background1
            source: "vanta-welcome.png"
            width: 467; height: 280
            fillMode: Image.PreserveAspectFit
            anchors.centerIn: parent
        }
        Text {
            anchors.horizontalCenter: background1.horizontalCenter
            anchors.top: background1.bottom
            anchors.topMargin: 12
            text: qsTr("Welcome to Vanta.<br/>" +
                  "Installation usually takes 5 to 15 minutes. Vanta is built on Debian 13 and KDE Plasma.")
            wrapMode: Text.WordWrap
            width: 600
            horizontalAlignment: Text.AlignHCenter
        }
    }

}
