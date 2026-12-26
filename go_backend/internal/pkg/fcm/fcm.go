package fcm

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"
	"time"

	"golang.org/x/oauth2"
	"golang.org/x/oauth2/google"
)

const fcmScope = "https://www.googleapis.com/auth/firebase.messaging"

type Client struct {
	projectID   string
	tokenSource oauth2.TokenSource
	httpClient  *http.Client
}

// New creates an FCM HTTP v1 client from a Google service account JSON file.
// Returns nil (disabled) when projectID or credentialsFile is empty.
func New(projectID, credentialsFile string) (*Client, error) {
	if projectID == "" || credentialsFile == "" {
		log.Println("[FCM] disabled (set fcm.project_id and fcm.credentials_file in config.yaml to enable)")
		return nil, nil
	}
	raw, err := os.ReadFile(credentialsFile)
	if err != nil {
		return nil, fmt.Errorf("read fcm credentials: %w", err)
	}
	creds, err := google.CredentialsFromJSON(context.Background(), raw, fcmScope)
	if err != nil {
		return nil, fmt.Errorf("parse fcm credentials: %w", err)
	}
	return &Client{
		projectID:   projectID,
		tokenSource: creds.TokenSource,
		httpClient:  &http.Client{Timeout: 10 * time.Second},
	}, nil
}

func (c *Client) Enabled() bool {
	return c != nil && c.projectID != "" && c.tokenSource != nil
}

// Send pushes a notification + data payload to a single FCM registration token.
func (c *Client) Send(ctx context.Context, deviceToken, title, body string, data map[string]string) error {
	if !c.Enabled() {
		return nil
	}
	tok, err := c.tokenSource.Token()
	if err != nil {
		return fmt.Errorf("fcm oauth token: %w", err)
	}
	endpoint := fmt.Sprintf("https://fcm.googleapis.com/v1/projects/%s/messages:send", c.projectID)
	payload := map[string]any{
		"message": map[string]any{
			"token": deviceToken,
			"notification": map[string]string{
				"title": title,
				"body":  body,
			},
			"data": data,
		},
	}
	buf, err := json.Marshal(payload)
	if err != nil {
		return err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(buf))
	if err != nil {
		return err
	}
	req.Header.Set("Authorization", "Bearer "+tok.AccessToken)
	req.Header.Set("Content-Type", "application/json")

	resp, err := c.httpClient.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		respBody, _ := io.ReadAll(io.LimitReader(resp.Body, 512))
		return fmt.Errorf("fcm status %d: %s", resp.StatusCode, string(respBody))
	}
	return nil
}
