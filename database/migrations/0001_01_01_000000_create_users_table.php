<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * PENGGANTI file bawaan Laravel dengan nama yang sama.
 * Tabel "users" bawaan TIDAK dibuat; akun disimpan di tabel "pengguna"
 * (lihat migration 2026_12_01_000100). Yang tetap dibuat di sini hanya
 * tabel pendukung autentikasi Laravel.
 */
return new class extends Migration
{
    public function up(): void
    {
        // Token reset password bawaan Laravel (KF-15). Token disimpan dalam bentuk hash.
        Schema::create('password_reset_tokens', function (Blueprint $table) {
            $table->string('email')->primary();
            $table->string('token');
            $table->timestamp('created_at')->nullable();
        });

        // Sesi login (SESSION_DRIVER=database). user_id berisi pengguna.id_pengguna.
        Schema::create('sessions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->unsignedInteger('user_id')->nullable()->index();
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->longText('payload');
            $table->integer('last_activity')->index();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sessions');
        Schema::dropIfExists('password_reset_tokens');
    }
};
