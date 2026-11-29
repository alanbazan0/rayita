@extends('emails.layout')
@section('title', __('¡Bienvenido a Rayita!'))
@section('preheader', __('Tu cuenta está lista.'))
@section('heading', __('¡Bienvenido a Rayita!'))
@section('content')
<p style="margin:0 0 6px;">{{ __('Hola :name,', ['name' => $userName]) }}</p>
<p style="margin:0 0 22px;">{{ __('Tu cuenta está lista. Marca cada día que cumplas y mira crecer tus rayitas.') }}</p>
<div style="font-size:13px;font-weight:800;letter-spacing:1.2px;color:#8A7A58;margin:0 0 12px;">{{ mb_strtoupper(__('Cómo empezar')) }}</div>
@foreach ([
    __('Crea tu primer hábito con un nombre, un color y un ícono.'),
    __('Marca el día de hoy con un toque.'),
    __('Si quieres, ponte una meta y elige desde qué fecha empezaste: tus rayitas cuentan desde ahí.'),
] as $i => $step)
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:0 0 12px;"><tr>
<td width="34" valign="top"><div style="width:26px;height:26px;line-height:26px;border-radius:13px;background:#5C5EDD;color:#FFFFFF;font-size:13px;font-weight:800;text-align:center;">{{ $i + 1 }}</div></td>
<td valign="top" style="font-size:15px;color:#17262A;">{{ $step }}</td>
</tr></table>
@endforeach
<p style="margin:20px 0 0;font-size:14px;color:#6B7A8F;">{{ __('Tus hábitos se guardan en tu cuenta: puedes entrar desde cualquier dispositivo.') }}</p>
@endsection
