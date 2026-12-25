# 07 — İzlenebilirlik Matrisi

`T-xx` ve `SEC-xx` kodları [08](08-test-plan.md)'dedir. "Test dosyası" sütunundaki `camps`, `test/camps_test.dart` demektir; bütün `SEC-xx` testleri `supabase/tests/rls_test.sql` dosyasındadır.

## Durumların anlamı (denetim 26.12.2026)
- **Geçti:** `02`'deki cümlesi, iş kuralları ve T senaryoları için geçen bir test veya kayıtlı bir deneme var.
- **Kaldı:** gereksinimin bir parçası uygulamada yok.
- **Test edilmedi:** kod var ama bir parçasının kanıtı yok; eksik parça yazılıdır. Sahte depoyla çalışan arayüz testi, sunucudaki kuralın kanıtı sayılmaz.

| Öncelik | Geçti | Kaldı | Test edilmedi | Toplam |
|---|---|---|---|---|
| P1 | 20 | 1 | 4 | 25 |
| P2 | 9 | 0 | 1 | 10 |
| P3 | 1 | 0 | 0 | 1 |
| Toplam | 30 | 1 | 5 | 36 |

## Gereksinimler
| Gereksinim | Öncelik | Tablolar | Ekranlar | Prompt | Test | Test dosyası | Durum | Kanıt veya eksik |
|---|---|---|---|---|---|---|---|---|
| FR-01 | P1 | profiles | S01–S03 | 03 | T-01, SEC-18 | auth_screens, validators | Geçti | Testler; emülatör 15.12.2026 |
| FR-02 | P1 | profiles | S01, S02, S08 | 03 | T-02, T-03, SEC-01 | auth_screens, secure_storage, supabase_service, redirect, router | Geçti | Testler; emülatör 15.12.2026 |
| FR-03 | P2 | – | S04, S08 | 03 | T-35 | auth_screens, change_password, profile_settings | **Test edilmedi** | Eksik: T-35'in son adımı, şifre değişince yeni şifreyle giriş (gerçek sunucuda). Kalanı testlerle geçti |
| FR-04 | P1 | profiles, fighter_profiles | S07 | 04 | T-04, SEC-11, SEC-19, SEC-21 | profile_settings | Geçti | Testler; emülatör 16.12.2026 |
| FR-05 | P1 | teams, team_members | S05 | 04 | T-05, SEC-20 | team_onboarding | Geçti | Testler; emülatör 16.12.2026 |
| FR-06 | P1 | team_invites | S12 | 04 | T-05, SEC-06 | team_members | Geçti | Testler; emülatör 16.12.2026 |
| FR-07 | P1 | team_invites, team_members | S05 | 04 | T-06, SEC-34 | team_onboarding | **Test edilmedi** | Eksik: süresi dolmuş, tükenmiş veya iptal edilmiş kodun ve ikinci dövüşçü üyeliğinin sunucuda reddi (BR-01, BR-03). Geçerli kodla katılma geçti |
| FR-08 | P1 | team_members, roles, role_permissions | S10, S11 | 04 | T-07, SEC-05, SEC-06, SEC-12, SEC-29 | team_members | **Test edilmedi** | Eksik: rol değiştirme ve üye çıkarmanın sunucuda çalışması; son Baş Antrenörün rol, çıkarma ve ayrılmada korunması (BR-02). Yalnız arayüz testi var |
| FR-10 | P2 | profiles, team_members | S08 | 04 | T-08, SEC-22, SEC-23 | profile_settings | Geçti | Testler; hesap silme emülatörde 16.12.2026 |
| FR-34 | P1 | team_members | S05, S06 | 03, 04 | T-22, SEC-14, SEC-17, SEC-20 | team_onboarding, router | Geçti | Testler; emülatör 16.12.2026 |
| FR-35 | P2 | geçmiş kayıt tabloları | S05, S32 | 11 | T-23, SEC-15 | reports, redirect | Geçti | Testler |
| FR-12 | P1 | team_members, fighter_profiles | S14, S15 | 05 | – | fighters | Geçti | Testler; emülatör 16.12.2026 |
| FR-13 | P1 | opponents | S29, S30 | 09A | T-19, SEC-02 | opponents | **Test edilmedi** | Eksik: maçı olan rakibin silinmesinin sunucuda reddi (T-19). Ekleme, düzenleme ve arama geçti |
| FR-14 | P1 | fights, fight_camps | S16–S18 | 05 | T-09, T-10, T-27, SEC-03, SEC-08, SEC-16, SEC-24, SEC-31 | camps, camp_detail | Geçti | Testler; emülatör 16.12.2026; T-10 yerel PostgreSQL 25.12.2026 |
| FR-15 | P2 | fights, fight_camps, fighter_profiles | S17 | 05 | SEC-31 | camp_detail | Geçti | Testler; emülatör 16.12.2026 |
| FR-16 | P1 | weight_targets | S17, S18 | 05 | T-24, SEC-04, SEC-24 | camps, camp_detail | Geçti | Testler; emülatör 16.12.2026 |
| FR-17 | P1 | weight_logs | S19, S20 | 06 | T-11, SEC-04, SEC-09 | daily_entry, weight | Geçti | Testler; emülatör 17.12.2026; T-11 yerel PostgreSQL 25.12.2026 |
| FR-18 | P1 | daily_checkins | S20 | 06 | SEC-29 | daily_entry | Geçti | Testler; emülatör 17.12.2026 |
| FR-19 | P1 | weight_logs, weight_targets | S06, S19 | 06 | – | weight, dashboard | Geçti | Testler; emülatör 17.12.2026 |
| FR-20 | P2 | weight_logs, weight_targets | S06, S19 | 06 | T-12, SEC-25, SEC-34 | weight, dashboard | Geçti | Testler; emülatör 17.12.2026 |
| FR-36 | P2 | fight_camps, weight_targets | S17–S19 | 05, 06 | T-24, T-25, SEC-25 | camps, weight | Geçti | Testler; emülatör 17.12.2026 |
| FR-37 | P2 | weight_logs | S17, S19 | 05, 06 | T-26, SEC-26 | camp_detail | Geçti | Testler; emülatör 17.12.2026 |
| FR-21 | P1 | pain_reports | S21, S26 | 08 | T-13, SEC-07, SEC-34 | health | Geçti | Testler; emülatör 19.12.2026 |
| FR-22 | P1 | injuries, injury_updates | S26, S27 | 08 | SEC-07, SEC-10, SEC-30, SEC-34 | health | **Test edilmedi** | Eksik: "İyileşti" güncellemesinin sakatlığın durumunu sunucuda değiştirmesi (`sync_injury_status`). Kayıt açma, yetkiler ve not yazma geçti |
| FR-23 | P1 | training_restrictions | S06, S14, S15, S25, S28 | 08 | T-14, SEC-28, SEC-32, SEC-34 | health, sparring, dashboard | **Kaldı** | S14'teki bayrak rozeti ve S15'teki bayraklar (`modules/fight-camp.md`) uygulamada yok. Sparring engeli, S28 ve dövüşçünün ana sayfası geçti |
| FR-24 | P1 | training_sessions | S22, S23 | 07 | T-30, T-31, T-33, SEC-27, SEC-29, SEC-37, SEC-38 | training | Geçti | Testler; emülatör 17.12.2026 ve 25.12.2026 |
| FR-25 | P1 | training_sessions | S22, S23 | 07 | T-15, T-29, SEC-27, SEC-36 | training, fist_mark | Geçti | Testler; emülatör 17.12.2026 ve 25.12.2026 |
| FR-26 | P1 | sparring_sessions, sparring_rounds | S24, S25 | 07 | T-16, T-34, SEC-10, SEC-28, SEC-39 | sparring | Geçti | Testler; emülatör 17.12.2026 |
| FR-27 | P2 | sparring_sessions | S24 | 07 | – | sparring | Geçti | Testler; emülatör 17.12.2026 |
| FR-28 | P1 | opponent_analyses, round_analyses | S31 | 09B | SEC-33 | analysis | Geçti | Testler; emülatör 20.12.2026 |
| FR-29 | P1 | opponent_analyses, round_analyses | S31 | 09B | T-17, SEC-33 | analysis | Geçti | Testler; emülatör 20.12.2026 |
| FR-30 | P1 | notifications | S09 | 10 | T-18, SEC-13, SEC-34 | notifications | Geçti | Testler; canlı sayaç emülatörde 20.12.2026 |
| FR-31 | P1 | (okuma) | S06 | 11 | T-20 | dashboard | Geçti | Testler; dövüşçü sayfası emülatörde 21.12.2026 |
| FR-32 | P2 | (okuma) | S32 | 11 | T-20, SEC-35 | reports | Geçti | Testler |
| FR-38 | P2 | (okuma) | S08, S32 | 11 | T-28 | reports, report_pdf, pdf_saver | Geçti | Testler; emülatör 22.12.2026 |
| FR-33 | P3 | – | S08 | 04 | T-21 | profile_settings | Geçti | Testler; emülatör 16.12.2026 |

Bir gereksinime değil bütün uygulamaya bakan testler: `async_view` (yükleniyor, hata, boş), `route_access` (rolün açabildiği ekranlar), `repository_order` (sıralama yönü), `models`, `brand_logo`, `color_language` (renk dili, T-32), `back_navigation` (geri dönüş, T-36).
