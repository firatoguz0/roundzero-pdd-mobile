# 07 — İzlenebilirlik Matrisi

`T-xx` ve `SEC-xx` kodları [08](08-test-plan.md)'dedir. "Test dosyası" sütunundaki `camps`, `test/camps_test.dart` demektir; bütün `SEC-xx` testleri `supabase/tests/rls_test.sql` dosyasındadır.

| Gereksinim | Tablolar | Ekranlar | Prompt | Test | Test dosyası | Durum |
|---|---|---|---|---|---|---|
| FR-01…03 | profiles | S01–S04, S08 | 03 | T-01…03, T-35, SEC-18 | auth_screens, profile_settings, change_password, validators, secure_storage, supabase_service, redirect, router | Yapıldı |
| FR-04 | profiles, fighter_profiles | S07 | 04 | T-04, SEC-19, SEC-21 | profile_settings | Yapıldı |
| FR-05…07 | teams, team_members, team_invites | S05, S12 | 04 | T-05, T-06, SEC-06, SEC-20, SEC-23 | team_onboarding, team_members | Yapıldı |
| FR-08 | team_members, roles, role_permissions | S10, S11 | 04 | T-07, SEC-29 | team_members | Yapıldı |
| FR-10 | profiles | S08 | 04 | T-08, SEC-22 | profile_settings | Yapıldı |
| FR-12, 14, 15 | fights, fight_camps | S14–S18 | 05 | T-09, T-10, T-27, SEC-31 | fighters, camps, camp_detail | Yapıldı (çakışan kamp kuralı 19.12.2026) |
| FR-13 | opponents | S29, S30 | 09A | T-19 | opponents | Yapıldı |
| FR-16…20 | weight_targets, weight_logs, daily_checkins | S18–S20 | 05, 06 | T-11, T-12 | weight, daily_entry, camps | Yapıldı |
| FR-21…23 | pain_reports, injuries, injury_updates, training_restrictions | S21, S26–S28 | 08 | T-13, T-14 | health | Yapıldı |
| FR-24, 25 | training_sessions | S22, S23 | 07 | T-15, T-29, SEC-27, SEC-29, SEC-36…38, T-30, T-31, T-33 | training, fist_mark | Yapıldı |
| FR-26, 27 | sparring_sessions, sparring_rounds | S24, S25 | 07 | T-16, T-34, SEC-28, SEC-39 | sparring | Yapıldı |
| FR-28, 29 | opponent_analyses, round_analyses | S31 | 09B | T-17 | analysis | Yapıldı |
| FR-30 | notifications | S09 | 10 | T-18 | notifications | Yapıldı |
| FR-31, 32 | (okuma) | S06, S32 | 11 | T-20 | dashboard, reports | Yapıldı |
| FR-33 | – | S08 | 04 | T-21 | profile_settings | Yapıldı |
| FR-34 | team_members | S05, S06 | 03, 04 | T-22, SEC-14 | team_onboarding, router | Yapıldı |
| FR-35 | geçmiş kayıt tabloları | S05, S32 | 11 | T-23, SEC-15 | reports, redirect | Yapıldı |
| FR-38 | (okuma) | S08, S32 | 11 | T-28 | reports, report_pdf, pdf_saver | Yapıldı |
| FR-36, 37 | fight_camps, weight_targets, weight_logs | S17, S18, S19 | 05, 06 | T-24…26, SEC-25, SEC-26 | camps, camp_detail, weight | Yapıldı |

Bir gereksinime değil bütün uygulamaya bakan testler: `async_view` (yükleniyor, hata, boş), `route_access` (rolün açabildiği ekranlar), `repository_order` (sıralama yönü), `models`, `brand_logo`, `color_language` (renk dili, T-32), `back_navigation` (geri dönüş, T-36).
