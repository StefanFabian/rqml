import QtQuick
import QtTest
import RQml.Elements

Item {
    height: 600
    width: 600

    SpeedSlider {
        id: slider
        from: -5.0
        height: 400
        to: 5.0
        value: 1.0
        width: 400
    }
    TestCase {
        function findDecimalFieldWith(item, minFrom, maxTo) {
            return findItemBy(item, function (c) {
                    return c && c.hasOwnProperty("decimals") && c.hasOwnProperty("from") && c.hasOwnProperty("to") && c.hasOwnProperty("value") && c.from === minFrom && c.to === maxTo;
                });
        }
        function findInnerSlider(item) {
            return findItemBy(item, function (c) {
                    return c && c.hasOwnProperty("orientation") && c.hasOwnProperty("stepSize") && c.hasOwnProperty("from") && c.hasOwnProperty("to") && c.hasOwnProperty("value") && !c.hasOwnProperty("decimals");
                });
        }

        // Helpers to locate inner items by property signature.
        function findItemBy(parentItem, predicate) {
            if (!parentItem)
                return null;
            if (predicate(parentItem))
                return parentItem;
            var children = parentItem.children || [];
            for (var i = 0; i < children.length; ++i) {
                var f = findItemBy(children[i], predicate);
                if (f)
                    return f;
            }
            return null;
        }

        // Helper: find the Button with text "0" (the reset button)
        function findResetButton(parentItem) {
            if (!parentItem)
                return null;
            if (parentItem.text === "0" && parentItem.clicked !== undefined)
                return parentItem;
            var children = parentItem.children || [];
            if (parentItem.contentItem)
                children = parentItem.contentItem.children;
            for (var i = 0; i < children.length; i++) {
                var found = findResetButton(children[i]);
                if (found)
                    return found;
            }
            return null;
        }
        function findValueField() {
            return findDecimalFieldWith(slider, slider.from, slider.to);
        }
        function init() {
            slider.value = 1.0;
        }
        function test_directionOrientation() {
            var innerSlider = findInnerSlider(slider);
            slider.direction = Qt.Horizontal;
            compare(innerSlider.orientation, Qt.Horizontal);
            slider.direction = Qt.Vertical;
            compare(innerSlider.orientation, Qt.Vertical);
        }
        function test_dragSliderUpdatesValueField() {
            // Move the inner Slider's value programmatically (the binding
            // already covers the "value moved by user" path) and confirm the
            // value field reflects the change.
            var innerSlider = findInnerSlider(slider);
            var valueField = findValueField();
            verify(innerSlider !== null);
            verify(valueField !== null);
            slider.value = 0;
            wait(20);
            innerSlider.value = 2.5;
            wait(20);
            compare(valueField.value, 2.5, "value field should follow slider movement");

            // Reset for any other tests.
            slider.value = 1.0;
        }
        function test_initialValue() {
            compare(slider.value, 1.0);
            compare(slider.from, -5.0);
            compare(slider.to, 5.0);
        }
        function test_negativeValue() {
            slider.value = -3.0;
            compare(slider.value, -3.0);
        }
        function test_resetButtonResetsToZero() {
            slider.value = 3.5;
            compare(slider.value, 3.5);

            // Find the "0" reset button by walking children
            var resetBtn = findResetButton(slider);
            verify(resetBtn !== null, "Reset button should exist");
            mouseClick(resetBtn);
            compare(slider.value, 0, "Value should be zero after clicking reset button");
        }
        function test_sliderBoundsFollowMinMaxFields() {
            var innerSlider = findInnerSlider(slider);
            // maxField is the one with from=0.1, to=100.0
            var maxField = findDecimalFieldWith(slider, 0.1, 100.0);
            // minField: from=-100, to=-0.1
            var minField = findDecimalFieldWith(slider, -100.0, -0.1);
            verify(maxField !== null);
            verify(minField !== null);
            // Min/max fields use decimals=1 (i.e. toPrecision(1)), so pick
            // single-significant-digit values that round-trip cleanly.
            maxField.value = 3;
            minField.value = -2;
            compare(innerSlider.to, 3, "slider.to should track maxField");
            compare(innerSlider.from, -2, "slider.from should track minField");
        }
        function test_sliderSyncsFromValueField() {
            var innerSlider = findInnerSlider(slider);
            verify(innerSlider !== null);
            // valueField has from/to equal to root.from/root.to.
            var valueField = findDecimalFieldWith(slider, slider.from, slider.to);
            verify(valueField !== null);
            valueField.value = 2.5;
            compare(innerSlider.value, 2.5, "slider should follow valueField changes");
        }
        function test_uncommittedLimitEditKeepsValue() {
            var innerSlider = findInnerSlider(slider);
            var maxField = findDecimalFieldWith(slider, 0.1, 100.0);
            verify(maxField !== null);
            var toBefore = innerSlider.to;
            slider.value = toBefore - 0.5;
            maxField.forceActiveFocus();
            maxField.selectAll();
            keyClick(Qt.Key_Backspace);
            compare(innerSlider.to, toBefore, "range should only change on commit");
            compare(slider.value, toBefore - 0.5, "clearing the limit field must not clamp the value");
            maxField.focus = false;
            compare(slider.to, toBefore, "empty commit should restore the previous limit");
        }
        function test_valueFieldStaysSyncedAfterTyping() {
            var innerSlider = findInnerSlider(slider);
            var valueField = findValueField();
            verify(innerSlider !== null);
            verify(valueField !== null);
            function type(str) {
                valueField.forceActiveFocus();
                valueField.selectAll();
                for (var i = 0; i < str.length; ++i)
                    keyClick(str[i]);
                keyClick(Qt.Key_Return);
            }
            slider.value = 0;
            type("1.5");
            compare(innerSlider.value, 1.5, "typed value should move the slider");
            innerSlider.value = -2;
            compare(valueField.value, -2, "value field should still follow the slider after typing");
            compare(valueField.text, "-2");
            type("1.5");
            compare(innerSlider.value, 1.5, "retyping the earlier value should move the slider again");
        }

        name: "SpeedSliderTest"
        when: windowShown
    }
}
