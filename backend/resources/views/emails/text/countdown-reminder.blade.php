{{ $title }}

{{ __('Hola :name,', ['name' => $userName]) }}
{{ $body }}

{{ __('Abre Rayita para marcarla como hecha o posponerla.') }}

--
Rayita · {{ __('Hábitos día a día') }}
{{ __('¿Necesitas ayuda? Escríbenos a :email.', ['email' => config('app.support_email')]) }}
@isset($email){{ __('Este correo se envió a :email.', ['email' => $email]) }}
@endisset
