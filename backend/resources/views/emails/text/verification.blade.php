{{ __('Verifica tu correo') }}

{{ __('Hola :name,', ['name' => $userName]) }}
{{ __('Usa este código para verificar tu correo en Rayita:') }}

    {{ $code }}

{{ __('El código vence en :minutes minutos. Si no creaste una cuenta, ignora este mensaje.', ['minutes' => $minutes]) }}
{{ __('Nunca compartas este código con nadie.') }}

--
Rayita · {{ __('Hábitos día a día') }}
{{ __('¿Necesitas ayuda? Escríbenos a :email.', ['email' => config('app.support_email')]) }}
@isset($email){{ __('Este correo se envió a :email.', ['email' => $email]) }}
@endisset
