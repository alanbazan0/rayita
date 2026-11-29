{{ __('Tu contraseña cambió') }}

{{ __('Hola :name,', ['name' => $userName]) }}
{{ __('La contraseña de tu cuenta de Rayita se cambió el :date. Por seguridad, cerramos las sesiones abiertas en tus dispositivos.', ['date' => $date]) }}

{{ __('Si no fuiste tú, escríbenos de inmediato a :email.', ['email' => config('app.support_email')]) }}

--
Rayita · {{ __('Hábitos día a día') }}
{{ __('¿Necesitas ayuda? Escríbenos a :email.', ['email' => config('app.support_email')]) }}
@isset($email){{ __('Este correo se envió a :email.', ['email' => $email]) }}
@endisset
