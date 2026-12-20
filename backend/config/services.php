<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    // Inicio de sesión con Google. El client ID "web" también se usa como serverClientId
    // en Android/iOS, así que es la audiencia de todos los ID tokens. No hay client secret.
    'google' => [
        'client_id' => env('GOOGLE_CLIENT_ID'),
        'ios_client_id' => env('GOOGLE_IOS_CLIENT_ID'),
    ],

    // Compras de Google Play. La cuenta de servicio (JSON en base64) necesita permiso
    // "Ver información financiera y administrar pedidos" en Play Console.
    'google_play' => [
        'package' => env('GOOGLE_PLAY_PACKAGE', 'com.rayita.app'),
        'remove_ads_product' => 'remove_ads',
        'service_account_b64' => env('GOOGLE_PLAY_SERVICE_ACCOUNT_B64'),
    ],

    // Firebase Cloud Messaging: llave JSON de la cuenta de servicio, en base64. Sin ella no se envían push.
    'fcm' => [
        'service_account_b64' => env('FCM_SERVICE_ACCOUNT_B64'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

];
