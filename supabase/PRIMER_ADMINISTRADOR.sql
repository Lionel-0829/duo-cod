-- Ejecutar DESPUES de instalar DUOCOD_INSTALACION_COMPLETA.sql
-- y DESPUES de registrar la cuenta que será administradora.
-- Reemplazá CORREO_DEL_ADMIN por el correo real de esa cuenta.

insert into private.admin_members (user_id)
select id
from auth.users
where lower(email) = lower('CORREO_DEL_ADMIN')
on conflict (user_id) do nothing;

-- Comprobación: debe aparecer una fila con el UUID de la cuenta elegida.
select a.user_id, u.email, a.granted_at
from private.admin_members a
join auth.users u on u.id = a.user_id;
