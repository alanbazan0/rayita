{{-- Plantilla común de los correos de Rayita: mismo encabezado, tarjeta y pie en todos. --}}
@php
    $logo = rtrim(config('app.web_url'), '/').'/email/logo.png';
    $support = config('app.support_email');
    $privacy = rtrim(config('app.web_url'), '/').'/privacidad';
    $font = "'Nunito','Segoe UI',Helvetica,Arial,sans-serif";
@endphp
<!DOCTYPE html>
<html lang="{{ app()->getLocale() }}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light">
<title>@yield('title')</title>
</head>
<body style="margin:0;padding:0;background:#F2F3F8;">
{{-- Texto que algunos clientes muestran junto al asunto en la bandeja de entrada. --}}
<div style="display:none;max-height:0;overflow:hidden;opacity:0;color:transparent;">@yield('preheader')&#847;&zwnj;&nbsp;&#847;&zwnj;&nbsp;&#847;&zwnj;&nbsp;</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#F2F3F8;">
<tr><td align="center" style="padding:28px 12px;">
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;">
    {{-- Encabezado: color de la marca con el logo y el nombre --}}
    <tr><td bgcolor="#5C5EDD" style="background:#5C5EDD;background-image:linear-gradient(135deg,#738AE6,#5C5EDD);border-radius:20px 20px 0 0;padding:26px 32px;">
      <table role="presentation" cellpadding="0" cellspacing="0"><tr>
        <td style="padding-right:14px;"><img src="{{ $logo }}" width="64" height="38" alt="" style="display:block;border:0;"></td>
        <td style="font-family:{!! $font !!};font-size:28px;font-weight:800;color:#FFFFFF;letter-spacing:.3px;">Rayita</td>
      </tr></table>
    </td></tr>
    {{-- Tarjeta con el contenido --}}
    <tr><td style="background:#FFFFFF;border-radius:0 0 20px 20px;padding:34px 32px 30px;font-family:{!! $font !!};color:#17262A;font-size:16px;line-height:1.55;">
      <h1 style="margin:0 0 18px;font-size:24px;line-height:1.25;font-weight:800;color:#17262A;">@yield('heading')</h1>
      @yield('content')
    </td></tr>
    {{-- Pie --}}
    <tr><td align="center" style="padding:22px 16px 6px;font-family:{!! $font !!};font-size:13px;line-height:1.6;color:#6B7A8F;">
      <div style="font-weight:700;color:#5C5EDD;">Rayita &middot; {{ __('Hábitos día a día') }}</div>
      <div>{{ __('¿Necesitas ayuda? Escríbenos a :email.', ['email' => $support]) }}</div>
      @isset($email)<div>{{ __('Este correo se envió a :email.', ['email' => $email]) }}</div>@endisset
      <div><a href="{{ $privacy }}" style="color:#6B7A8F;">{{ __('Política de privacidad') }}</a></div>
    </td></tr>
  </table>
</td></tr>
</table>
</body>
</html>
