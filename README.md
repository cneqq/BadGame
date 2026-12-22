# BadGame · альфа-альфа

Первый экран: «Играть» и «Настройки». Игра офлайн, без звука. Один герой, равнина с камнями, на которых можно стоять, и пять разных нейтралов. За победы начисляется опыт. С повышением уровня можно прокачать умения.

У героя 680 HP, 279 маны и базовая атака 59–65. Стартовые значения по [данным Valve для Bloodseeker](https://www.dota2.com/datafeed/herodata?language=english&hero_id=4). Числовые ориентиры для оригинальных нейтралов: [Harpy Scout](https://liquipedia.net/dota2/Harpy_Scout), [Centaur Courser](https://liquipedia.net/dota2/Centaur_Courser), [Kobold](https://liquipedia.net/dota2/Kobold), [Wildwing](https://liquipedia.net/dota2/Wildwing) и [Ogre Frostmage](https://liquipedia.net/dota2/Ogre_Frostmage). Графика оригинальная. Правила боя и поведение не копируют Dota.

## Запуск Godot

Открыть `project.godot` в Godot 4.8 (Compatibility) и нажать F5. На телефоне игра рассчитана на альбомную ориентацию. Элементы управления на экране.

## Сборка для Android

Настроить Android SDK/JDK и установить шаблоны экспорта той же версии, что и редактор. Пресет `Android` собирает debug APK для arm64:

```bash
mkdir -p build
godot --headless --editor --path . --import
godot --headless --path . --export-debug Android build/BadGame.apk
```

Debug-сборка для проверки вне магазина. Релизная подпись не настроена.

Клавиатура: A/D — движение, пробел — прыжок, J — атака, Q/E — умения, U — прокачка, Esc — назад/пауза.

Проверки: `godot --headless --path . --script res://tests/smoke.gd` и `godot --headless --path . --script res://tests/rocks.gd`.
