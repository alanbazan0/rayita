@extends('emails.layout')
@section('title', __('Tu código de verificación de Rayita'))
@section('preheader', __('Tu código es :code', ['code' => $code]))
@section('heading', __('Verifica tu correo'))
@section('content')
<p style="margin:0 0 6px;">{{ __('Hola :name,', ['name' => $userName]) }}</p>
<p style="margin:0;">{{ __('Usa este código para verificar tu correo en Rayita:') }}</p>
@include('emails.partials.code', ['code' => $code])
<p style="margin:0 0 10px;font-size:14px;color:#6B7A8F;">{{ __('El código vence en :minutes minutos. Si no creaste una cuenta, ignora este mensaje.', ['minutes' => $minutes]) }}</p>
<p style="margin:0;font-size:14px;color:#6B7A8F;">{{ __('Nunca compartas este código con nadie.') }}</p>
@endsection
