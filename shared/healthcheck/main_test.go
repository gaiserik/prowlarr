package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestCheck(t *testing.T) {
	mux := http.NewServeMux()
	mux.HandleFunc("/ping", func(http.ResponseWriter, *http.Request) {})
	mux.Handle("/redirect", http.RedirectHandler("/ping", http.StatusTemporaryRedirect))
	mux.Handle("/loop", http.RedirectHandler("/loop", http.StatusTemporaryRedirect))
	mux.Handle("/external", http.RedirectHandler("http://example.com/", http.StatusFound))
	mux.HandleFunc("/down", func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(503) })
	srv := httptest.NewServer(mux)
	addr := strings.TrimPrefix(srv.URL, "http://")
	for path, healthy := range map[string]bool{
		"/ping": true, "/redirect": true, "/loop": false, "/external": false, "/down": false, "/missing": false,
	} {
		if err := check(addr, path); (err == nil) != healthy {
			t.Errorf("%s: healthy=%v, err=%v", path, healthy, err)
		}
	}
	srv.Close()
	if check(addr, "/ping") == nil {
		t.Error("stopped server accepted / serveur arrêté accepté")
	}
}
