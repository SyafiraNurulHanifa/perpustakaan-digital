<?php

namespace App\Support;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

/**
 * KF-16 / UC-22: mengambil data bibliografis dari ISBN untuk MENGISI form Tambah Buku.
 * Petugas tetap memeriksa hasilnya lalu mengisi kategori, stok, lokasi rak, dan harga.
 *
 * Urutan: Google Books -> Open Library -> null (petugas isi manual).
 * Dipanggil hanya dari server (API key tidak pernah dikirim ke browser).
 *
 * config/services.php:
 *   'google_books' => ['key' => env('GOOGLE_BOOKS_KEY')],
 *   'open_library' => ['user_agent' => env('OPEN_LIBRARY_UA', 'PerpustakaanKelompok8 (email@domain.ac.id)')],
 */
class BukuApi
{
    /**
     * @return array{judul:string,penulis:?string,penerbit:?string,tahun_terbit:?int,
     *               sinopsis:?string,cover_url:?string,sumber_data:string,id_sumber:string}|null
     */
    public static function cariIsbn(string $isbn): ?array
    {
        $isbn = preg_replace('/[^0-9Xx]/', '', $isbn);
        if (! in_array(strlen($isbn), [10, 13], true)) {
            return null;
        }

        return self::googleBooks($isbn) ?? self::openLibrary($isbn);
    }

    private static function googleBooks(string $isbn): ?array
    {
        try {
            $res = Http::timeout(8)->get('https://www.googleapis.com/books/v1/volumes', [
                'q'   => "isbn:{$isbn}",
                'key' => config('services.google_books.key'),
            ]);
            $item = $res->successful() ? ($res->json('items.0') ?? null) : null;
            if (! $item) {
                return null;
            }
            $v = $item['volumeInfo'] ?? [];

            return [
                'judul'        => $v['title'] ?? '',
                'penulis'      => isset($v['authors']) ? implode(', ', $v['authors']) : null,
                'penerbit'     => $v['publisher'] ?? null,
                'tahun_terbit' => self::tahun($v['publishedDate'] ?? null),
                'sinopsis'     => isset($v['description']) ? strip_tags($v['description']) : null,
                'cover_url'    => isset($v['imageLinks']['thumbnail'])
                                    ? str_replace('http://', 'https://', $v['imageLinks']['thumbnail']) : null,
                'sumber_data'  => 'google_books',
                'id_sumber'    => $item['id'],
            ];
        } catch (Throwable $e) {
            Log::warning('Google Books gagal: '.$e->getMessage());

            return null;
        }
    }

    private static function openLibrary(string $isbn): ?array
    {
        try {
            // Open Library meminta User-Agent berisi nama aplikasi dan kontak
            $res = Http::timeout(8)
                ->withHeaders(['User-Agent' => config('services.open_library.user_agent')])
                ->get('https://openlibrary.org/api/books', [
                    'bibkeys' => "ISBN:{$isbn}", 'jscmd' => 'data', 'format' => 'json',
                ]);
            $d = $res->successful() ? ($res->json("ISBN:{$isbn}") ?? null) : null;
            if (! $d) {
                return null;
            }

            return [
                'judul'        => $d['title'] ?? '',
                'penulis'      => isset($d['authors']) ? implode(', ', array_column($d['authors'], 'name')) : null,
                'penerbit'     => $d['publishers'][0]['name'] ?? null,
                'tahun_terbit' => self::tahun($d['publish_date'] ?? null),
                'sinopsis'     => null,
                'cover_url'    => $d['cover']['medium'] ?? null,
                'sumber_data'  => 'open_library',
                'id_sumber'    => basename($d['key'] ?? $isbn),
            ];
        } catch (Throwable $e) {
            Log::warning('Open Library gagal: '.$e->getMessage());

            return null;
        }
    }

    /** Unduh sampul ke storage/app/public/cover agar tidak bergantung pada link luar. */
    public static function simpanCover(?string $url): ?string
    {
        if (! $url) {
            return null;
        }
        try {
            $res = Http::timeout(8)->get($url);
            if (! $res->successful() || ! str_starts_with($res->header('Content-Type'), 'image/')) {
                return null;
            }
            $path = 'cover/'.Str::uuid().'.jpg';
            Storage::disk('public')->put($path, $res->body());

            return $path;
        } catch (Throwable) {
            return null;
        }
    }

    private static function tahun(?string $tanggal): ?int
    {
        // Kolom YEAR MySQL hanya menerima 1901-2155; tahun lebih lama dikosongkan
        if (! $tanggal || ! preg_match('/(\d{4})/', $tanggal, $m)) {
            return null;
        }
        $tahun = (int) $m[1];

        return ($tahun >= 1901 && $tahun <= 2155) ? $tahun : null;
    }
}
