// 色分けを見比べるためのサンプル（値はすべて例）
package main

import (
	"context"
	"errors"
	"fmt"
	"net/netip"
	"sync"
	"time"
)

// 定数・iota
const (
	LevelDebug Level = iota
	LevelInfo
	LevelError
)

type Level int

// struct とタグ・埋め込み
type Server struct {
	Name    string        `json:"name" yaml:"name"`
	Addr    netip.Addr    `json:"addr"`
	Port    uint16        `json:"port,omitempty"`
	Timeout time.Duration `json:"timeout"`
	Labels  map[string]string
	sync.Mutex
}

// interface とメソッド
type Pinger interface {
	Ping(ctx context.Context) error
}

func (s *Server) Ping(ctx context.Context) error {
	s.Lock()
	defer s.Unlock()
	if !s.Addr.IsValid() {
		return fmt.Errorf("server %q: %w", s.Name, ErrInvalidAddr)
	}
	return nil
}

// error の定義と判定
var ErrInvalidAddr = errors.New("invalid address")

// generics（型パラメータ・制約）
type Number interface {
	~int | ~int64 | ~float64
}

func Sum[T Number](xs ...T) T {
	var total T
	for _, x := range xs {
		total += x
	}
	return total
}

func Map[S ~[]E, E, R any](s S, f func(E) R) []R {
	out := make([]R, 0, len(s))
	for _, v := range s {
		out = append(out, f(v))
	}
	return out
}

// goroutine・channel・select
func worker(ctx context.Context, jobs <-chan int, results chan<- string, wg *sync.WaitGroup) {
	defer wg.Done()
	for {
		select {
		case <-ctx.Done():
			return
		case j, ok := <-jobs:
			if !ok {
				return
			}
			results <- fmt.Sprintf("job %d done", j)
		}
	}
}

func main() {
	// 文字列・raw 文字列・rune・byte・数値リテラル
	greeting := "こんにちは\tGo\n"
	raw := `C:\path\no\escape`
	r := 'ア'
	b := byte('x')
	hex, oct, bin, big := 0xFF, 0o755, 0b1010, 1_000_000
	pi := 3.14159
	fmt.Println(greeting, raw, r, b, hex, oct, bin, big, pi)

	srv := &Server{
		Name:    "web1",
		Addr:    netip.MustParseAddr("192.0.2.10"),
		Port:    8080,
		Timeout: 5 * time.Second,
		Labels:  map[string]string{"env": "dev"},
	}
	var p Pinger = srv
	if err := p.Ping(context.Background()); errors.Is(err, ErrInvalidAddr) {
		panic(err)
	}

	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()

	jobs := make(chan int, 3)
	results := make(chan string, 3)
	var wg sync.WaitGroup
	for i := range 2 {
		wg.Add(1)
		go worker(ctx, jobs, results, &wg)
		_ = i
	}
	for j := 1; j <= 3; j++ {
		jobs <- j
	}
	close(jobs)
	go func() { wg.Wait(); close(results) }()
	for msg := range results {
		fmt.Println(msg)
	}

	fmt.Println(Sum(1, 2, 3), Sum(1.5, 2.5))
	fmt.Println(Map([]int{1, 2}, func(n int) string { return fmt.Sprint(n * 2) }))

	switch lvl := LevelInfo; lvl {
	case LevelDebug:
		fallthrough
	case LevelInfo:
		fmt.Println("info")
	default:
		fmt.Println("other")
	}
}
