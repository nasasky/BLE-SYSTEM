package admin

import (
	"strconv"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"

	"go_backend/internal/middleware"
	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/db"
	"go_backend/internal/pkg/response"
)

type PatrolHandler struct {
	DB *gorm.DB
}

func (h *PatrolHandler) ListPoints(c *gin.Context) {
	var list []mysql.PatrolPoint
	if err := h.DB.Scopes(db.TenantScope(middleware.GetTenantID(c))).Order("id DESC").Find(&list).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, list)
}

func (h *PatrolHandler) CreatePoint(c *gin.Context) {
	var req mysql.PatrolPoint
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	req.TenantID = tenantID
	if req.TriggerRSSI == 0 {
		req.TriggerRSSI = -75
	}
	if req.BeaconID > 0 && req.DeviceID == "" {
		var b mysql.Beacon
		if err := h.DB.Where("id = ? AND tenant_id = ?", req.BeaconID, tenantID).First(&b).Error; err == nil {
			req.DeviceID = b.DeviceID
			req.VenueID = b.VenueID
		}
	}
	if err := h.DB.Create(&req).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, req)
}

func (h *PatrolHandler) DeletePoint(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	if err := h.DB.Where("id = ? AND tenant_id = ?", id, middleware.GetTenantID(c)).Delete(&mysql.PatrolPoint{}).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, nil)
}

func (h *PatrolHandler) ListTasks(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	var tasks []mysql.PatrolTask
	if err := h.DB.Scopes(db.TenantScope(tenantID)).Order("id DESC").Find(&tasks).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	type taskResp struct {
		mysql.PatrolTask
		TotalPoints   int `json:"total_points"`
		CheckedPoints int `json:"checked_points"`
	}
	out := make([]taskResp, 0, len(tasks))
	for _, t := range tasks {
		total := 0
		for _, p := range strings.Split(t.PointIDs, ",") {
			if strings.TrimSpace(p) != "" {
				total++
			}
		}
		var checked int64
		_ = h.DB.Model(&mysql.PatrolCheckin{}).
			Where("tenant_id = ? AND task_id = ?", tenantID, t.ID).
			Distinct("point_id").Count(&checked).Error
		out = append(out, taskResp{
			PatrolTask:    t,
			TotalPoints:   total,
			CheckedPoints: int(checked),
		})
	}
	response.OK(c, out)
}

func (h *PatrolHandler) CreateTask(c *gin.Context) {
	var req struct {
		Title      string   `json:"title" binding:"required"`
		AssigneeID uint64   `json:"assignee_id" binding:"required"`
		PointIDs   []uint64 `json:"point_ids" binding:"required,min=1"`
		DueAt      string   `json:"due_at" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	dueAt, err := time.Parse(time.RFC3339, req.DueAt)
	if err != nil {
		dueAt, err = time.ParseInLocation("2006-01-02 15:04:05", req.DueAt, time.Local)
		if err != nil {
			response.BadRequest(c, "invalid due_at format")
			return
		}
	}
	parts := make([]string, 0, len(req.PointIDs))
	for _, id := range req.PointIDs {
		parts = append(parts, strconv.FormatUint(id, 10))
	}
	task := mysql.PatrolTask{
		TenantID:   middleware.GetTenantID(c),
		Title:      req.Title,
		AssigneeID: req.AssigneeID,
		PointIDs:   strings.Join(parts, ","),
		DueAt:      dueAt,
		Status:     "pending",
	}
	if err := h.DB.Create(&task).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, task)
}

func (h *PatrolHandler) DeleteTask(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	tenantID := middleware.GetTenantID(c)
	_ = h.DB.Where("task_id = ? AND tenant_id = ?", id, tenantID).Delete(&mysql.PatrolCheckin{}).Error
	_ = h.DB.Where("id = ? AND tenant_id = ?", id, tenantID).Delete(&mysql.PatrolTask{}).Error
	response.OK(c, nil)
}

func (h *PatrolHandler) ListCheckins(c *gin.Context) {
	var list []mysql.PatrolCheckin
	if err := h.DB.Scopes(db.TenantScope(middleware.GetTenantID(c))).Order("checked_in_at DESC").Limit(200).Find(&list).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, list)
}
