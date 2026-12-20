@extends('emails.layout')
@section('title', $title)
@section('preheader', $body)
@section('heading', $title)
@section('content')
<p style="margin:0 0 6px;">{{ __('Hola :name,', ['name' => $userName]) }}</p>
<p style="margin:0 0 16px;">{{ $body }}</p>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr>
<td bgcolor="#FBF4E4" style="background:#FBF4E4;border:1px solid #E9DDC2;border-radius:14px;padding:16px 18px;font-size:14px;color:#17262A;">
{{ __('Abre Rayita para marcarla como hecha o posponerla.') }}
</td></tr></table>
@endsection
