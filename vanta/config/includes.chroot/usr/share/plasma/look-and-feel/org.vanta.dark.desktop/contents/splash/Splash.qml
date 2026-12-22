/*
    Vanta startup splash. Plasma shows this while the desktop starts, after
    the Plymouth boot splash. Dark Vanta background, Vanta logo and a
    violet-to-cyan progress bar with a moving pulse.

    SPDX-FileCopyrightText: 2026 Vanta Project
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick 2.15

Rectangle {
    id: root

    color: "#04040A"
    property int stage

    onStageChanged: {
        if (stage == 2) {
            introAnimation.running = true;
        }
    }

    FontLoader {
        id: fontDisplay
        source: "file:///usr/share/fonts/truetype/vanta/ArchivoBlack-Regular.ttf"
    }
    FontLoader {
        id: fontCondMedium
        source: "file:///usr/share/fonts/truetype/vanta/BarlowCondensed-Medium.ttf"
    }

    Image {
        anchors.fill: parent
        source: "images/bg.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        Image {
            id: logo
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.34)
            source: "images/vanta-logo.png"
            sourceSize.width: 140
            sourceSize.height: 140
            width: 128
            height: 128
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: 8
            text: "VANTA"
            color: "#F2F0FF"
            font.family: fontDisplay.name
            font.pixelSize: 46
            font.letterSpacing: 10
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: 70
            text: "DARK. FAST. YOURS."
            color: "#A78BFA"
            font.family: fontCondMedium.name
            font.pixelSize: 18
            font.letterSpacing: 5
            opacity: 0.9
        }

        // Progress bar: dark track, violet-to-cyan fill, moving pulse dot.
        Rectangle {
            id: track
            width: 360
            height: 8
            radius: 4
            color: "#17152A"
            border.width: 1
            border.color: "#598B5CF6"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: 132

            Rectangle {
                id: fill
                width: Math.round(parent.width * 0.28)
                height: parent.height
                radius: 4
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#8B5CF6" }
                    GradientStop { position: 0.5; color: "#6D7BF7" }
                    GradientStop { position: 1.0; color: "#22D3EE" }
                }
            }
            Rectangle {
                id: dot
                width: 12
                height: 12
                radius: 6
                y: -3
                color: "#E0FBFF"
                border.width: 2
                border.color: "#22D3EE"
                opacity: 0.9
                SequentialAnimation on x {
                    running: true
                    loops: Animation.Infinite
                    NumberAnimation {
                        from: 0
                        to: 348
                        duration: 1700
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }

    OpacityAnimator {
        id: introAnimation
        running: false
        target: content
        from: 0
        to: 1
        duration: 600
        easing.type: Easing.InOutQuad
    }
}
