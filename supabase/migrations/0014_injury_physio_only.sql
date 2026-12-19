-- RoundZero 0014: sakatlık kaydını yalnız Fizyo yazar.
-- Baş Antrenör sakatlığı okur ama açamaz, güncelleyemez, rehabilitasyon notu yazamaz.
-- Kısıtlama bayrağı (restrictions) Baş Antrenörde kalır: fizyosu olmayan takımda da
-- "Sparring Yasak" bayrağı konabilsin.
begin;

delete from public.role_permissions rp
using public.roles r, public.permissions p
where rp.role_id = r.id and rp.permission_id = p.id
  and r.code = 'head_coach' and p.module = 'injuries' and p.action in ('create', 'update');

commit;
