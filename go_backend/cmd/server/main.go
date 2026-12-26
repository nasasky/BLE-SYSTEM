package main

import (
	"context"
	"flag"
	"fmt"
	"log"

	"go_backend/internal/config"
	mongomodel "go_backend/internal/model/mongo"
	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/db"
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

	r := router.Setup(cfg, clients)
	addr := fmt.Sprintf(":%d", cfg.Server.Port)
	log.Printf("go_backend listening on %s", addr)
	if err := r.Run(addr); err != nil {
		log.Fatalf("server exited: %v", err)
	}
}
