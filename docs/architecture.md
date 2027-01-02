# Архитектура GUDK

Текущий контракт корневой сцены, игровые подсистемы и форматы данных описаны в [TECHNICAL_ARCHITECTURE.md](TECHNICAL_ARCHITECTURE.md). При изменении контракта обновляйте этот документ и проверку tests/smoke.gd.

Границы наружной геометрии и физики проверяют [тест ресурсов](../tests/part03_exterior_resources.gd) и [прохождение маршрута](../tests/part03_exterior_regression.gd). Устройство библиотеки материалов и воспроизводимые измерения приведены в [отчёте этапа 01](part03_realism_performance.md).
