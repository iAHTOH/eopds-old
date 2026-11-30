package config

import "testing"

// TestResolveLibraryPath проверяет маппинг «хост-путь → контейнерный путь»:
// пользователь вводит абсолютный путь на хосте, а сканер/чтение файлов
// работают с точкой монтирования внутри контейнера (/books).
func TestResolveLibraryPath(t *testing.T) {
	cfg := Config{
		HostLib: "/srv/dev-disk-by-uuid-e831/e-Book",
		RootLib: "/books",
	}
	cases := []struct {
		in, want string
	}{
		// Точное совпадение корня → контейнерный корень.
		{"/srv/dev-disk-by-uuid-e831/e-Book", "/books"},
		// Вложенный путь: префикс заменяется, остаток сохраняется.
		{"/srv/dev-disk-by-uuid-e831/e-Book/authors/Ivanov", "/books/authors/Ivanov"},
		// Конечный слэш у ввода не мешает.
		{"/srv/dev-disk-by-uuid-e831/e-Book/", "/books/"},
		// Пробелы по краям обрезаются.
		{"  /srv/dev-disk-by-uuid-e831/e-Book/sub  ", "/books/sub"},
		// Путь вне хост-корня возвращается как есть (уже контейнерный).
		{"/books/other", "/books/other"},
		{"/data/books", "/data/books"},
		// Пустая строка → пусто.
		{"", ""},
	}
	for _, c := range cases {
		if got := cfg.ResolveLibraryPath(c.in); got != c.want {
			t.Errorf("ResolveLibraryPath(%q) = %q, want %q", c.in, got, c.want)
		}
	}
}

// TestResolveLibraryPathNoMapping: если HostLib не задан (развёртывание без
// маппинга), путь возвращается без изменений.
func TestResolveLibraryPathNoMapping(t *testing.T) {
	cfg := Config{RootLib: "/books"}
	if got := cfg.ResolveLibraryPath("/some/host/path"); got != "/some/host/path" {
		t.Errorf("без HostLib путь не должен меняться, got %q", got)
	}
}

// TestLibraryRootResolves: LibraryRoot берёт первый путь сканирования и
// резолвит его в контейнерный.
func TestLibraryRootResolves(t *testing.T) {
	cfg := Config{
		HostLib:   "/srv/disk/e-Book",
		RootLib:   "/books",
		ScanPaths: []string{"/srv/disk/e-Book/more"},
	}
	if got := cfg.LibraryRoot(); got != "/books/more" {
		t.Errorf("LibraryRoot() = %q, want /books/more", got)
	}
	// Без заданных путей — контейнерный корень по умолчанию.
	empty := Config{RootLib: "/books"}
	if got := empty.LibraryRoot(); got != "/books" {
		t.Errorf("LibraryRoot() пустой = %q, want /books", got)
	}
}
