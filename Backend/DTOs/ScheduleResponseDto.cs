namespace Backend.DTOs;

public class ScheduleResponseDto
{
    public Guid CourseId { get; set; }
    public string CourseCode { get; set; } = string.Empty;
    public string ClassName { get; set; } = string.Empty;
    public int DayOfWeek { get; set; }
    public string Date { get; set; } = string.Empty;
    public string CourseName { get; set; } = string.Empty;
    public string StartTime { get; set; } = string.Empty;
    public string EndTime { get; set; } = string.Empty;
    public string Room { get; set; } = string.Empty;
    public int PendingLeaveCount { get; set; } = 0;
    public bool IsAttendanceTaken { get; set; } = false;
}
