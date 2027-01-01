// Minimal HTTP probe for FROM scratch images, which have neither shell nor curl.
// Sonde HTTP minimale pour les images FROM scratch, qui n'ont ni shell ni curl.
//
//	healthcheck 127.0.0.1:9696 /ping
//
// Exits 0 on a 2xx response, 1 otherwise. One redirect is followed, on the same
// server: Prowlarr redirects /ping when it has a URL base. The net/http package
// is avoided: smaller binary, fewer CVEs to track.
//
// Code 0 si la réponse est 2xx, 1 sinon. Une redirection est suivie une fois,
// sur le même serveur : Prowlarr redirige /ping quand il a une URL de base. Le
// paquet net/http est évité : binaire plus petit, moins de CVE à suivre.
package main

import (
	"bufio"
	"fmt"
	"net"
	"os"
	"strings"
	"time"
)

const timeout = 4 * time.Second

func check(addr, path string) error {
	status, location, err := get(addr, path)
	if err == nil && strings.HasPrefix(status, "3") && strings.HasPrefix(location, "/") {
		status, _, err = get(addr, location)
	}
	if err != nil {
		return err
	}
	if len(status) != 3 || status[0] != '2' {
		return fmt.Errorf("unexpected HTTP status / statut HTTP inattendu: %q", status)
	}
	return nil
}

func get(addr, path string) (status, location string, err error) {
	conn, err := net.DialTimeout("tcp", addr, timeout)
	if err != nil {
		return "", "", err
	}
	defer conn.Close()
	if err := conn.SetDeadline(time.Now().Add(timeout)); err != nil {
		return "", "", err
	}
	if _, err := fmt.Fprintf(conn, "GET %s HTTP/1.1\r\nHost: %s\r\nConnection: close\r\n\r\n", path, addr); err != nil {
		return "", "", err
	}
	lines := bufio.NewScanner(conn)
	for first := true; lines.Scan() && lines.Text() != ""; first = false {
		if first {
			// "HTTP/1.1 200 OK"
			fields := strings.Fields(lines.Text())
			if len(fields) < 2 || !strings.HasPrefix(fields[0], "HTTP/1.") {
				return "", "", fmt.Errorf("not an HTTP response / réponse non HTTP: %q", lines.Text())
			}
			status = fields[1]
		} else if name, value, ok := strings.Cut(lines.Text(), ":"); ok && strings.EqualFold(name, "Location") {
			location = strings.TrimSpace(value)
		}
	}
	return status, location, lines.Err()
}

func main() {
	if len(os.Args) != 3 {
		fmt.Fprintln(os.Stderr, "usage: healthcheck HOST:PORT PATH")
		os.Exit(2)
	}
	if err := check(os.Args[1], os.Args[2]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
