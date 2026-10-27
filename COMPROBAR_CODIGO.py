from pathlib import Path
import json

root = Path(__file__).resolve().parent
checks = {
    'sources': ['ChecklistKarApp.swift','Models.swift','API.swift','SecureKey.swift','ChecklistStore.swift','Notifications.swift','Theme.swift','MainView.swift'],
    'assets': ['Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png', 'Resources/Assets.xcassets/AppIcon.appiconset/Contents.json'],
    'configs': ['project.yml', 'ABRIR_EN_MAC.command'],
}
for group, names in checks.items():
    for name in names:
        file = root / ('Sources/' + name if group == 'sources' else name)
        assert file.is_file() and file.stat().st_size > 0, f'Falta {name}'

models = (root/'Sources/Models.swift').read_text(encoding='utf-8')
api = (root/'Sources/API.swift').read_text(encoding='utf-8')
view = (root/'Sources/MainView.swift').read_text(encoding='utf-8')
notif = (root/'Sources/Notifications.swift').read_text(encoding='utf-8')
store = (root/'Sources/ChecklistStore.swift').read_text(encoding='utf-8')
assert 'persona == "Kar"' in api or 'decoded.persona == "Kar"' in api
assert 'script.google.com/macros/s/AKfycbzLx6UWd4KHXyKPTlx6KQSh_sK5bnMV001oWnJPNuk2ZPakYA1Bf1IQB5DsZYS9_aZI/exec' in api
assert 'text/plain; charset=utf-8' in api
assert all(x in models for x in ('publicarComentario','eliminarComentario','matchesFilter','LocalReminder'))
assert 'TaskNotifications.schedule' in store and 'TaskNotifications.cancel' in store
assert 'UNCalendarNotificationTrigger' in notif
assert all(x in (view + models) for x in ('Comentarios','Finalizadas','Lluvia','Recordar','Rango de creación'))
assert 'kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly' in (root/'Sources/SecureKey.swift').read_text(encoding='utf-8')
assert json.loads((root/'Resources/Assets.xcassets/AppIcon.appiconset/Contents.json').read_text())['images'][0]['filename']=='AppIcon-1024.png'
assert (root/'Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').stat().st_size>10000
print('PASS: estructura iOS, API compartida, identidad Kar, filtros, comentarios, notificaciones, corazón y Keychain')
