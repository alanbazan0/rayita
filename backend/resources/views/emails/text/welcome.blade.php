{{ __('¡Bienvenido a Rayita!') }}

{{ __('Hola :name,', ['name' => $userName]) }}
{{ __('Tu cuenta está lista. Marca cada día que cumplas y mira crecer tus rayitas.') }}

{{ __('Cómo empezar') }}
1. {{ __('Crea tu primer hábito con un nombre, un color y un ícono.') }}
2. {{ __('Marca el día de hoy con un toque.') }}
3. {{ __('Si quieres, ponte una meta y elige desde qué fecha empezaste: tus rayitas cuentan desde ahí.') }}

{{ __('Tus hábitos se guardan en tu cuenta: puedes entrar desde cualquier dispositivo.') }}

--
Rayita · {{ __('Hábitos día a día') }}
{{ __('¿Necesitas ayuda? Escríbenos a :email.', ['email' => config('app.support_email')]) }}
@isset($email){{ __('Este correo se envió a :email.', ['email' => $email]) }}
@endisset
