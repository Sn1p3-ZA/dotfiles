import QtQuick
import qs.modules.theme

QtObject {
    id: root

    property string error: ""

    function load(ctx) {
        error = ""
    }

    function reset() {
        error = ""
    }

    function validate() {
        return ""
    }

    function toPayload() {
        return ({})
    }

    function submit(callback) {
        const validationError = validate()
        if (validationError && validationError !== "") {
            error = validationError
            if (callback) {
                callback(false, validationError)
            }
            return false
        }
        error = ""
        if (callback) {
            callback(true, toPayload())
        }
        return true
    }
}
