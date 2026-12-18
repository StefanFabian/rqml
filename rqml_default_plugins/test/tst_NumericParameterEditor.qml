/*
 * Copyright (C) 2025  Stefan Fabian
 *
 * This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, either version 3 of the License, or
 *  (at your option) any later version.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  You should have received a copy of the GNU General Public License
 *  along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */
import QtQuick
import QtTest
import Ros2

Item {
    id: root

    height: 200
    width: 400

    Utils {
        id: helpers

    }
    Loader {
        id: editorLoader

        width: parent.width
    }
    TestCase {
        function init() {
            Ros2.reset();
        }
        function loadEditor(paramType, value) {
            editorLoader.source = "";
            editorLoader.setSource("../qml/elements/ParameterEditor/NumericParameterEditor.qml", {
                "modelData": {
                    "nodeName": "/unknown_node",
                    "paramName": "p",
                    "paramType": paramType,
                    "value": value
                }
            });
            tryCompare(editorLoader, "status", Loader.Ready);
            return editorLoader.item;
        }
        function test_fieldFollowsExternalUpdateAfterEdit(data) {
            var editor = loadEditor(data.paramType, 1);
            var field = helpers.findChild(editor, data.field);
            verify(field !== null);
            compare(field.value, 1);

            // Edit by typing; the set fails (unknown node) and the editor resets the field.
            field.forceActiveFocus();
            field.selectAll();
            keyClick(Qt.Key_5);
            keyClick(Qt.Key_Return);

            // A later update from the node must still reach the field.
            editor.paramValue = 7;
            compare(field.value, 7, "field should show externally updated parameter value");
        }
        function test_fieldFollowsExternalUpdateAfterEdit_data() {
            return [
                {
                    "tag": "integer",
                    "paramType": 2,
                    "field": "intField_p"
                },
                {
                    "tag": "double",
                    "paramType": 3,
                    "field": "doubleField_p"
                }
            ];
        }

        name: "NumericParameterEditorTest"
        when: windowShown
    }
}
