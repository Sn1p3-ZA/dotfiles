# Waves Shell BASE (`modules/ui`)

Styled wrappers over Qt Quick Controls + Quickshell `IconImage`. Import `qs.modules.ui`. Theme tokens: `qs.modules.theme` → `Styling`.

Widgets that belong to one feature stay with that feature, not here.

## Bind pattern (Vue `v-model` equivalent)

QML bindings are **one-way**. Editable fields use draft state + write-back on user signals.

```qml
FormModel {
    id: form
    property string title: ""
    function validate() { return title.trim() === "" ? "Required" : "" }
    function toPayload() { return ({ title: title.trim() }) }
}

FormField {
    value: form.title
    onValueEdited: form.title = value
}
```

Rules:

- **Display** → bind to stores (services, `Panels`).
- **Forms** → `FormModel` draft; `load` / `reset` / `validate` / `toPayload` / `submit`; commit on Save only.
- Prefer `onTextEdited` / `onValueEdited` / `onToggled` / `checkedEdited` / `onMoved` — not every `on*Changed` during load.
- Do not assign into a property that must stay store-bound.

## Controls

| Type | Notes |
|------|--------|
| `Button` | `variant`: primary/secondary/danger/ghost/icon; `size`: md/sm |
| `IconButton` | `iconName`, `enabled`, `toolTipText` |
| `TextField` / `TextArea` | `error`; `value` (readonly mirror of `text`); `valueEdited` |
| `FormField` | label + field + helper/error; `value` / `valueEdited` |
| `CheckBox` / `RadioButton` / `Switch` | `checkedEdited` on user toggle |
| `ComboBox` | Qt `valueRole` / `currentValue`; Waves bind: `selectedValue` / `selectedValueEdited` |
| `Slider` / `SpinBox` | `valueEdited` on user change |
| `SegmentedControl` | `model` string list or `{label}`; `currentIndex` / `activated` |
| `TabBar` / `TabButton` | underline tabs |
| `Card` | `elevated`, `bordered` |
| `Badge` | `severity`: neutral/success/warning/danger |
| `Dialog` | `title`, body default, `footer` slot |
| `Popup` | thin styled popup |
| `Alert` | banner; `severity`, `dismissible` |
| `ToastHost` + `ToastBus` | `ToastBus.show(msg, severity, action?)` |
| `BusyIndicator` / `ProgressBar` | loading / sync |
| `Menu` / `MenuItem` / `MenuSeparator` | tray/home menus |
| `ItemDelegate` | list row |
| `FormSection` / `SettingsRow` | settings layouts |
| `FormModel` | draft bag base (`error`, `submit`, hooks) |
| `StyledText` | Use instead of `Text`, so the font setting applies |
| `AccentPicker` | Swatches and hex field for the accent |
| `Label`, `Separator`, `ScrollView`, `ToolTip`, `Panel`, `Row`, `Column` | layout chrome |
| `IconHandler` | SVG from `assets/icons/` |

## Toast

```qml
ToastBus.show("Saved", "success")
ToastBus.show("Failed", "danger", "Retry")
```

Needs one `ToastHost` in a window. Nothing hosts one at the moment.
