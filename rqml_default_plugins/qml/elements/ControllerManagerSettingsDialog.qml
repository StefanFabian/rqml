import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import RQml.Elements
import RQml.Fonts
import "../interfaces"

Dialog {
    id: root

    property var settings: null

    anchors.centerIn: parent
    modal: true
    standardButtons: Dialog.Ok
    title: qsTr("Controller Manager Settings")
    width: Math.min(parent.width * 0.8, 480)

    onAboutToShow: {
        // User interaction breaks the bindings, so the controls are re-synced explicitly.
        strictnessComboBox.currentIndex = d.indexOfStrictness(d.strictness);
        activateAsapCheckBox.checked = d.activateAsap;
        timeoutSpinBox.value = d.switchTimeout;
    }

    QtObject {
        id: d

        readonly property bool activateAsap: root.settings?.activate_asap ?? false
        readonly property int strictness: root.settings?.switch_strictness ?? ControllerManagerInterface.Strictness.Auto
        readonly property var strictnessOptions: [
            {
                "label": "BEST_EFFORT",
                "value": ControllerManagerInterface.Strictness.BestEffort,
                "description": qsTr("Skips transitions that are not necessary and never aborts on failure.")
            },
            {
                "label": "STRICT",
                "value": ControllerManagerInterface.Strictness.Strict,
                "description": qsTr("Aborts the entire switch and reports an error if anything goes wrong.")
            },
            {
                "label": "AUTO",
                "value": ControllerManagerInterface.Strictness.Auto,
                "description": qsTr("Resolves the controller chain automatically so that all dependent controllers activate within the same update iteration. Once resolved, the switch is strict: it fails and reports an error if it cannot be performed.")
            },
            {
                "label": "FORCE_AUTO",
                "value": ControllerManagerInterface.Strictness.ForceAuto,
                "description": qsTr("Like AUTO, but also deactivates any running controller that blocks the requested activation by claiming a conflicting interface.")
            }
        ]
        readonly property real switchTimeout: root.settings?.switch_timeout ?? 0

        function indexOfStrictness(value) {
            const index = strictnessOptions.findIndex(option => option.value === value);
            return index !== -1 ? index : strictnessOptions.findIndex(option => option.value === ControllerManagerInterface.Strictness.Auto);
        }
    }
    ColumnLayout {
        anchors.fill: parent

        Label {
            font.bold: true
            text: qsTr("Switch Strictness:")
        }
        ComboBox {
            id: strictnessComboBox

            Layout.fillWidth: true
            currentIndex: d.indexOfStrictness(d.strictness)
            model: d.strictnessOptions
            objectName: "cmSettingsStrictnessComboBox"
            textRole: "label"
            valueRole: "value"

            // The initial binding must not persist, the plugin writes the defaults.
            onCurrentValueChanged: {
                if (!root.visible || !root.settings || currentValue === undefined || currentValue === root.settings.switch_strictness)
                    return;
                root.settings.switch_strictness = currentValue;
            }
        }
        Hint {
            Layout.fillWidth: true
            objectName: "cmSettingsStrictnessDescription"
            text: d.strictnessOptions[d.indexOfStrictness(d.strictness)].description
        }
        RowLayout {
            Layout.fillWidth: true
            objectName: "cmSettingsStrictnessWarning"
            spacing: 8
            visible: d.strictness === ControllerManagerInterface.Strictness.Auto || d.strictness === ControllerManagerInterface.Strictness.ForceAuto

            Text {
                Layout.alignment: Qt.AlignTop
                color: Material.color(Material.Orange)
                font.family: IconFont.name
                text: IconFont.iconWarning
            }
            Hint {
                Layout.fillWidth: true
                Layout.preferredHeight: contentHeight
                text: qsTr("AUTO and FORCE_AUTO are not implemented by the ros2_control controller_manager. It accepts the request and behaves like BEST_EFFORT.")
            }
        }
        CheckBox {
            id: activateAsapCheckBox

            Layout.fillWidth: true
            Layout.topMargin: 8
            checked: d.activateAsap
            objectName: "cmSettingsActivateAsapCheckBox"
            text: qsTr("Activate as soon as possible")

            onToggled: {
                if (!root.settings)
                    return;
                root.settings.activate_asap = checked;
            }
        }
        Hint {
            Layout.fillWidth: true
            text: qsTr("Activates the controllers as soon as their hardware dependencies are ready, waits for all interfaces to be ready otherwise.")
        }
        Label {
            Layout.topMargin: 8
            font.bold: true
            text: qsTr("Switch Timeout:")
        }
        DecimalSpinBox {
            id: timeoutSpinBox

            decimals: 1
            from: 0
            objectName: "cmSettingsTimeoutSpinBox"
            stepSize: 0.5
            suffix: qsTr(" s")
            to: 60
            value: d.switchTimeout

            onValueChanged: {
                if (!root.visible || !root.settings || root.settings.switch_timeout === value)
                    return;
                root.settings.switch_timeout = value;
            }
        }
        Hint {
            Layout.fillWidth: true
            text: qsTr("Time to wait for pending controllers before aborting. Zero uses the controller manager's default of 1 s.")
        }
    }
}
