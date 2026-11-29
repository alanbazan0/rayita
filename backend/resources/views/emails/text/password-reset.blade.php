{{ __('Restablece tu contraseña') }}

{{ __('Hola :name,', ['name' => $userName]) }}
{{ __('Recibimos una solicitud para restablecer la contraseña de tu cuenta. Usa este código en la app:') }}

    {{ $code }}

{{ __('El código vence en :minutes minutos. Si no lo pediste, ignora este mensaje: tu contraseña no cambiará.', ['minutes' => $minutes]) }}
{{ __('Nunca compartas este código con nadie.') }}

--
Rayita · {{ __('Hábitos día a día') }}
{{ __('¿Necesitas ayuda? Escríbenos a :email.', ['email' => config('app.support_email')]) }}
@isset($email){{ __('Este correo se envió a :email.', ['email' => $email]) }}
@endisset
