package main

import (
	"context"
	"flag"
	"fmt"
	"log"
	"net"

	"go_backend/internal/config"
	mongomodel "go_backend/internal/model/mongo"
	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/db"
	"go_backend/internal/pkg/fcm"
	"go_backend/internal/pkg/notify"
	"go_backend/internal/router"
)

func main() {
	cfgPath := flag.String("config", "configs/config.yaml", "path to config file")
	migrateOnly := flag.Bool("migrate-only", false, "run database migration and exit")
	flag.Parse()

	cfg, err := config.Load(*cfgPath)
	if err != nil {
		log.Fatalf("load config failed: %v", err)
	}

	clients, err := db.Init(cfg)
	if err != nil {
		log.Fatalf("init databases failed: %v", err)
	}

	if err := mysql.AutoMigrateAndSeed(clients.MySQL); err != nil {
		log.Fatalf("mysql migrate failed: %v", err)
	}
	if err := mongomodel.EnsureIndexes(context.Background(), clients.Mongo); err != nil {
		log.Fatalf("mongodb index failed: %v", err)
	}

	if *migrateOnly {
		log.Println("MySQL auto-migrate/seed and MongoDB index setup succeeded.")
		return
	}

	fcmClient, err := fcm.New(cfg.FCM.ProjectID, cfg.FCM.CredentialsFile)
	if err != nil {
		log.Fatalf("init fcm failed: %v", err)
	}

	// Start background overdue patrol checker (sends FCM reminders).
	notify.StartOverduePatrolWatcher(context.Background(), clients.MySQL, clients.Redis, fcmClient)

	r := router.Setup(cfg, clients, fcmClient)
	host := cfg.Server.Host
	if host == "" {
		host = "0.0.0.0"
	}
	addr := fmt.Sprintf("%s:%d", host, cfg.Server.Port)
	log.Printf("go_backend listening on %s", addr)
	logLANURLs(cfg.Server.Port)
	if err := r.Run(addr); err != nil {
		log.Fatalf("server exited: %v", err)
	}
}

func logLANURLs(port int) {
	addrs, err := net.InterfaceAddrs()
	if err != nil {
		return
	}
	for _, a := range addrs {
		ipNet, ok := a.(*net.IPNet)
		if !ok || ipNet.IP.IsLoopback() {
			continue
		}
		ip4 := ipNet.IP.To4()
		if ip4 == nil || ip4.IsLinkLocalUnicast() {
			continue
		}
		log.Printf("  App API LAN URL: http://%s:%d/api/v1/app", ip4.String(), port)
	}
}
