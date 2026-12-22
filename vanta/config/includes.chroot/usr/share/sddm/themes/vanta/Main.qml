/*
    Vanta login screen (SDDM greeter theme).

    SPDX-FileCopyrightText: 2026 Vanta Project
    SPDX-License-Identifier: GPL-3.0-or-later

    Plain QtQuick only, so it does not depend on extra QML modules.
    Near-black Vanta background, Vanta logo, Archivo Black and
    Barlow Condensed text, violet and cyan accents, centred layout.
*/

import QtQuick 2.15

Item {
    id: root

    width: 1920
    height: 1080

    property string message: ""
    property bool busy: false
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0

    FontLoader {
        id: fontDisplay
        source: "file:///usr/share/fonts/truetype/vanta/ArchivoBlack-Regular.ttf"
    }
    FontLoader {
        id: fontCond
        source: "file:///usr/share/fonts/truetype/vanta/BarlowCondensed-SemiBold.ttf"
    }
    FontLoader {
        id: fontCondMedium
        source: "file:///usr/share/fonts/truetype/vanta/BarlowCondensed-Medium.ttf"
    }

    function tryLogin() {
        if (root.busy) {
            return;
        }
        root.message = "";
        var user = userInput.text.replace(/^\s+|\s+$/g, "");
        if (user.length === 0) {
            root.message = "Type your user name.";
            userInput.forceActiveFocus();
            return;
        }
        root.busy = true;
        sddm.login(user, passwordInput.text, root.sessionIndex);
    }

    Image {
        id: background
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    // Subtle dark layer, so the form stays readable on every screen.
    Rectangle {
        anchors.fill: parent
        color: "#4004040A"
    }

    // Top: clock and date.
    Column {
        id: topClock
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 46
        spacing: 0

        Text {
            id: clockTime
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#F4F2FF"
            font.family: fontDisplay.name
            font.pixelSize: 34
            text: Qt.formatTime(new Date(), "HH:mm")
        }
        Text {
            id: clockDate
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#A78BFA"
            font.family: fontCondMedium.name
            font.pixelSize: 19
            font.letterSpacing: 1
        }
        Timer {
            interval: 1000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: {
                const now = new Date();
                clockTime.text = Qt.formatTime(now, "HH:mm");
                clockDate.text = Qt.locale().toString(now, "dddd, d MMMM");
            }
        }
    }

    // Brand: Vanta logo, wordmark, tagline.
    Column {
        id: brand
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -170
        spacing: 10

        Image {
            id: logo
            anchors.horizontalCenter: parent.horizontalCenter
            source: config.logo
            sourceSize.width: 128
            sourceSize.height: 128
            width: 100
            height: 100
            fillMode: Image.PreserveAspectFit
            smooth: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "VANTA"
            color: "#F2F0FF"
            font.family: fontDisplay.name
            font.pixelSize: 46
            font.letterSpacing: 10
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 96
            height: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#8B5CF6" }
                GradientStop { position: 1.0; color: "#22D3EE" }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 4
            text: "DARK. FAST. YOURS."
            color: "#A78BFA"
            font.family: fontCondMedium.name
            font.pixelSize: 18
            font.letterSpacing: 5
        }
    }

    // Login box.
    Rectangle {
        id: box
        width: 400
        height: form.implicitHeight + 60
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 130
        radius: 16
        color: "#D90A0A14"
        border.width: 1
        border.color: "#738B5CF6"

        Column {
            id: form
            x: 30
            y: 28
            width: parent.width - 60
            spacing: 10

            Text {
                text: "SIGN IN"
                color: "#EDEBFA"
                font.family: fontCond.name
                font.pixelSize: 22
                font.letterSpacing: 3
            }

            Text {
                topPadding: 4
                text: "USER NAME"
                color: "#8F8AB8"
                font.family: fontCondMedium.name
                font.pixelSize: 16
                font.letterSpacing: 2
            }
            Rectangle {
                width: parent.width
                height: 44
                radius: 8
                color: "#14121F"
                border.width: 1
                border.color: userInput.activeFocus ? "#22D3EE" : "#3A3560"

                TextInput {
                    id: userInput
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#F2F0FF"
                    selectionColor: "#8B5CF6"
                    selectedTextColor: "#FFFFFF"
                    font.family: fontCondMedium.name
                    font.pixelSize: 22
                    clip: true
                    text: (userModel && userModel.lastUser) ? userModel.lastUser : ""
                    onAccepted: passwordInput.forceActiveFocus()
                }
            }

            Text {
                topPadding: 4
                text: "PASSWORD"
                color: "#8F8AB8"
                font.family: fontCondMedium.name
                font.pixelSize: 16
                font.letterSpacing: 2
            }
            Rectangle {
                width: parent.width
                height: 44
                radius: 8
                color: "#14121F"
                border.width: 1
                border.color: passwordInput.activeFocus ? "#22D3EE" : "#3A3560"

                TextInput {
                    id: passwordInput
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#F2F0FF"
                    selectionColor: "#8B5CF6"
                    selectedTextColor: "#FFFFFF"
                    font.family: fontCondMedium.name
                    font.pixelSize: 22
                    echoMode: TextInput.Password
                    passwordCharacter: "\u2022"
                    clip: true
                    focus: true
                    onAccepted: root.tryLogin()
                }
            }

            Text {
                width: parent.width
                height: 22
                text: root.message
                color: "#FF9BB8"
                font.family: fontCondMedium.name
                font.pixelSize: 18
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            Rectangle {
                id: loginButton
                width: parent.width
                height: 46
                radius: 10
                opacity: (root.busy || loginArea.pressed) ? 0.75 : 1.0
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#8B5CF6" }
                    GradientStop { position: 1.0; color: "#22D3EE" }
                }
                Text {
                    anchors.centerIn: parent
                    text: root.busy ? "PLEASE WAIT" : "LOG IN"
                    color: "#07070E"
                    font.family: fontDisplay.name
                    font.pixelSize: 18
                    font.letterSpacing: 3
                }
                MouseArea {
                    id: loginArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tryLogin()
                }
            }
        }
    }

    // Footer: product name on the left, power actions on the right.
    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 34
        anchors.bottomMargin: 26
        text: "VANTA LINUX"
        color: "#8A8AA3"
        font.family: fontCondMedium.name
        font.pixelSize: 16
        font.letterSpacing: 5
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 34
        anchors.bottomMargin: 22
        spacing: 12

        Rectangle {
            width: restartText.implicitWidth + 32
            height: 38
            radius: 8
            color: restartArea.containsMouse ? "#261E33" : "#CC12101C"
            border.width: 1
            border.color: "#4D8B5CF6"
            visible: sddm.canReboot
            Text {
                id: restartText
                anchors.centerIn: parent
                text: "RESTART"
                color: "#D9D0FA"
                font.family: fontCond.name
                font.pixelSize: 17
                font.letterSpacing: 2
            }
            MouseArea {
                id: restartArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sddm.reboot()
            }
        }

        Rectangle {
            width: powerText.implicitWidth + 32
            height: 38
            radius: 8
            color: powerArea.containsMouse ? "#261E33" : "#CC12101C"
            border.width: 1
            border.color: "#4D22D3EE"
            visible: sddm.canPowerOff
            Text {
                id: powerText
                anchors.centerIn: parent
                text: "SHUT DOWN"
                color: "#D9D0FA"
                font.family: fontCond.name
                font.pixelSize: 17
                font.letterSpacing: 2
            }
            MouseArea {
                id: powerArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sddm.powerOff()
            }
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.message = "Wrong user name or password.";
            passwordInput.text = "";
            passwordInput.forceActiveFocus();
        }
        function onLoginSucceeded() {
            root.opacity = 0;
        }
    }

    Timer {
        interval: 300
        running: true
        repeat: false
        onTriggered: {
            if (userInput.text.length > 0) {
                passwordInput.forceActiveFocus();
            } else {
                userInput.forceActiveFocus();
            }
        }
    }
}
