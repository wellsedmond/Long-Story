# Long · источники материалов

Карты поверхностей и небесная панорама взяты из [Poly Haven](https://polyhaven.com/license) по CC0. Для автономной сборки сеть не требуется.

| Набор | Автор | Сторона |
|---|---|---|
| [concrete_pavement_02](https://polyhaven.com/a/concrete_pavement_02) | Charlotte Baglioni | 2048 |
| [grass_ground](https://polyhaven.com/a/grass_ground) | Charlotte Baglioni | 1024 |
| [bark_brown_02](https://polyhaven.com/a/bark_brown_02) | Rob Tuytel | 1024 |
| [plywood](https://polyhaven.com/a/plywood) | Rob Tuytel | 1024 |
| [concrete_floor_02](https://polyhaven.com/a/concrete_floor_02) | Rob Tuytel | 1024 |
| [denim_fabric_03](https://polyhaven.com/a/denim_fabric_03) | colormass, Rico Cilliers | 1024 |
| [rusty_painted_metal](https://polyhaven.com/a/rusty_painted_metal) | Amal Kumar | 1024 |
| [rubberized_track](https://polyhaven.com/a/rubberized_track) | Charlotte Baglioni | 1024 |
| [kloofendal_48d_partly_cloudy_puresky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) | Poly Haven | 4096 × 2048 |

WebP хранит диффузный цвет RGB и AO в альфа-канале. Во втором файле с суффиксом _surface каналы RG задают XY нормали OpenGL, B задаёт шероховатость, альфа равна 1 − 0,8 × metalness. Минимальная альфа 0,2 сохраняет цветовые данные при кодировании. У ткани и окрашенных поверхностей шейдер задаёт долю металла по типу материала. Карты сжатые на диске, в памяти GPU используются RGBA8 и мип-уровни.
