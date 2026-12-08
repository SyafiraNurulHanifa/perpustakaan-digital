<?php

namespace App\Models;

use Illuminate\Contracts\Auth\MustVerifyEmail;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;

/**
 * Akun login (admin & anggota) — tabel "pengguna", pengganti model User bawaan.
 * Daftarkan di config/auth.php: providers.users.model = App\Models\Pengguna::class
 *
 * MustVerifyEmail: akun yang belum verifikasi email tidak bisa masuk ke
 * route ber-middleware "verified" (KF-15).
 */
class Pengguna extends Authenticatable implements MustVerifyEmail
{
    use Notifiable;

    protected $table = 'pengguna';
    protected $primaryKey = 'id_pengguna';

    /** Kolom yang boleh diisi massal. role, status, dan kolom sistem sengaja tidak. */
    protected $fillable = ['username', 'nama', 'email', 'password'];

    protected $hidden = ['password', 'remember_token'];

    protected function casts(): array
    {
        return [
            'email_verified_at'       => 'datetime',
            'email_baru_diminta_pada' => 'datetime',
            'setuju_ketentuan_pada'   => 'datetime',
            'last_login'              => 'datetime',
            'wajib_ganti_password'    => 'boolean',
            'password'                => 'hashed',
        ];
    }

    public function anggota(): HasOne
    {
        return $this->hasOne(Anggota::class, 'id_pengguna', 'id_pengguna');
    }

    public function isAdmin(): bool
    {
        return $this->role === 'admin';
    }

    public function isAktif(): bool
    {
        return $this->status === 'aktif';
    }
}
