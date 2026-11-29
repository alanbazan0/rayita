@extends('emails.layout')
@section('title', __('Restablece tu contraseña de Rayita'))
@section('preheader', __('Tu código es :code', ['code' => $code]))
@section('heading', __('Restablece tu contraseña'))
@section('content')
<p style="margin:0 0 6px;">{{ __('Hola :name,', ['name' => $userName]) }}</p>
<p style="margin:0;">{{ __('Recibimos una solicitud para restablecer la contraseña de tu cuenta. Usa este código en la app:') }}</p>
@include('emails.partials.code', ['code' => $code])
<p style="margin:0 0 10px;font-size:14px;color:#6B7A8F;">{{ __('El código vence en :minutes minutos. Si no lo pediste, ignora este mensaje: tu contraseña no cambiará.', ['minutes' => $minutes]) }}</p>
<p style="margin:0;font-size:14px;color:#6B7A8F;">{{ __('Nunca compartas este código con nadie.') }}</p>
@endsection
