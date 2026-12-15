-- RoundZero 0005: sağlık verisi rızası veritabanında da zorunlu (bağımsız inceleme, adım 3)
-- Sorun: rıza yalnız uygulamada zorunluydu. Anon anahtarla doğrudan /auth/v1/signup
-- isteği atan biri rızasız hesap açıp sağlık verisi girebiliyordu.
-- Düzeltme: rıza 'true' değilse hesap hiç oluşmaz (tetikleyici işlemi geri alır).
-- Fonksiyonun mevcut izinleri (0003'te geri alınmıştı) `create or replace` ile korunur.
begin;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_name text := trim(left(trim(coalesce(new.raw_user_meta_data->>'full_name','')), 80));
begin
  if coalesce(new.raw_user_meta_data->>'health_consent', '') <> 'true' then
    raise exception 'sağlık verisi için açık rıza gerekli' using errcode = '23514';
  end if;
  insert into public.profiles (id, full_name, health_consent_at)
  values (new.id,
          case when char_length(v_name) >= 2 then v_name else 'Yeni Kullanıcı' end,
          now());
  return new;
end $$;

commit;
