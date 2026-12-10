# SonarQube — Setup & Cara Menjalankan (Nine Apps)

> Referensi: [`Agents.md`](./Agents.md) §3.9 · Dibuat 10 Des 2026

## 1. Komponen

| Komponen | Detail |
|---|---|
| Server | SonarQube Community Build 26.11 (Docker container `sonarqube`, `http://localhost:9000`) |
| Plugin Dart | `sonar-flutter-plugin-0.6.1.jar` (insideapp-fr), sha256 `87882a2c…2c7def`, di `/opt/sonarqube/extensions/plugins/` |
| Scanner | `D:\sonarqube\sonar-scanner-6.2.1.4610-windows-x64` |
| Konfigurasi proyek | `sonar-project.properties` (tanpa token) |

## 2. Cara menjalankan

```bash
flutter test --coverage                       # menghasilkan coverage/lcov.info
flutter test --machine > tests.output         # hasil test untuk Sonar
sonar-scanner -Dsonar.token=$SONAR_TOKEN      # token dari env var, JANGAN ditulis di file
```

Token disimpan hanya di environment variable `SONAR_TOKEN` (Agents.md §3.9).

## 3. Quality Profile "Nine Flutter" (bahasa Dart)

Salinan dari profil bawaan `dartanalyzer` (317 aturan), dengan **16 aturan dinonaktifkan** → **301 aturan aktif**.

| Aturan dinonaktifkan | Alasan |
|---|---|
| `prefer_double_quotes` | Bertentangan dengan `prefer_single_quotes` (konvensi proyek) |
| `always_use_package_imports` | Bertentangan dengan `prefer_relative_imports` (konvensi proyek) |
| `always_specify_types` | Bertentangan dengan `omit_local_variable_types` |
| `prefer_final_parameters` | Bertentangan dengan `avoid_final_parameters` |
| `unnecessary_final` | Bertentangan dengan `prefer_final_locals` |
| `public_member_api_docs` | Untuk paket publik, bukan aplikasi |
| `diagnostic_describe_all_properties` | Untuk paket widget publik, bukan aplikasi |
| `avoid_classes_with_only_static_members` | Bertentangan dengan pola token desain (`AppColors`, `AppSpacing`, dll.) |
| `one_member_abstracts` | Bertentangan dengan kontrak Clean Architecture (`UseCase`, interface repository/data source) |
| `do_not_use_environment` | `EnvConfig` sengaja memakai `--dart-define` (konfigurasi lewat env, Agents.md §3.9) |
| `lines_longer_than_80_chars` | Panjang baris diatur `dart format` |
| `sort_constructors_first`, `always_put_required_named_parameters_first`, `prefer_expression_function_bodies`, `always_put_control_body_on_new_line`, `sort_pub_dependencies` | Murni urutan/gaya penulisan, tidak memengaruhi kualitas |

Dampak: code smell turun dari **13.056 → 515**. Sisa temuan relevan: `discarded_futures`, `avoid_redundant_argument_values`, `avoid_catches_without_on_clauses`, `avoid_dynamic_calls`, `function_cognitive_complexity`, dll.

## 4. Quality Gate "Nine Gate"

Dipasang ke proyek `nine-autoseries-mobile`. Kondisi diturunkan dari Agents.md §3.9:

| Kondisi | Gagal bila |
|---|---|
| Vulnerabilities (seluruh kode) | > 0 |
| Security hotspots ditinjau (kode baru) | < 100% |
| Coverage (kode baru) | < 80% |
| Reliability rating (kode baru) | lebih buruk dari A |
| Security rating (kode baru) | lebih buruk dari A |
| Maintainability rating (kode baru) | lebih buruk dari A |
| Duplikasi baris (kode baru) | > 3% |

Kondisi bawaan `new_violations > 0` **dihapus** karena satu code smell minor saja membuat gate gagal. Penggantinya rating A di atas.

## 5. Status per 10 Des 2026, 13:11

| Kondisi | Nilai | Status |
|---|---|---|
| Vulnerabilities | 0 | ✅ |
| Hotspots ditinjau | 100% (6 false positive ditandai SAFE dengan alasan) | ✅ |
| Reliability / Security / Maintainability | A / A / A | ✅ |
| Duplikasi | 0,0% | ✅ |
| Coverage | **57,8%** | ❌ |

**Gate: ERROR (hanya karena coverage).** Target 80% dikejar per modul mulai Fase 1.
