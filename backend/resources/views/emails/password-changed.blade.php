@extends('emails.layout')
@section('title', __('Tu contraseña de Rayita cambió'))
@section('preheader', __('Por seguridad, cerramos tus sesiones abiertas.'))
@section('heading', __('Tu contraseña cambió'))
@section('content')
<p style="margin:0 0 6px;">{{ __('Hola :name,', ['name' => $userName]) }}</p>
<p style="margin:0 0 16px;">{{ __('La contraseña de tu cuenta de Rayita se cambió el :date. Por seguridad, cerramos las sesiones abiertas en tus dispositivos.', ['date' => $date]) }}</p>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr>
<td bgcolor="#FBF4E4" style="background:#FBF4E4;border:1px solid #E9DDC2;border-radius:14px;padding:16px 18px;font-size:14px;color:#17262A;">
{{ __('Si no fuiste tú, escríbenos de inmediato a :email.', ['email' => config('app.support_email')]) }}
</td></tr></table>
@endsection
