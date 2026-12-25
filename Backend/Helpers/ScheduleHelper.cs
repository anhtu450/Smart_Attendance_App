using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;

namespace Backend.Helpers;

public class ParsedSchedule
{
    public int DayOfWeek { get; set; }
    public string Date { get; set; } = string.Empty;
    public string StartTime { get; set; } = string.Empty;
    public string EndTime { get; set; } = string.Empty;
}

public static class ScheduleHelper
{
    // Mapping Ca học ra giờ bắt đầu và kết thúc
    private static readonly Dictionary<int, (string Start, string End)> CaToTime = new()
    {
        { 1, ("07:00", "07:50") },
        { 2, ("08:00", "08:50") },
        { 3, ("09:00", "09:50") },
        { 4, ("10:00", "10:50") },
        { 5, ("11:00", "11:50") },
        { 6, ("13:00", "13:50") },
        { 7, ("14:00", "14:50") },
        { 8, ("15:00", "15:50") },
        { 9, ("16:00", "16:50") },
        { 10, ("17:00", "17:50") },
        { 11, ("18:00", "18:50") },
        { 12, ("19:00", "19:50") }
    };

    /// <summary>
    /// Phân tích chuỗi thời gian như "Thứ 2 (Ca 1-3) & Thứ 4 (Ca 1-3)"
    /// </summary>
    public static List<ParsedSchedule> ParseSchedule(string thoiGianHoc)
    {
        var results = new List<ParsedSchedule>();
        if (string.IsNullOrWhiteSpace(thoiGianHoc))
            return results;

        var parts = thoiGianHoc.Split('&', StringSplitOptions.RemoveEmptyEntries);
        foreach (var part in parts)
        {
            try 
            {
                string timeStr = part.Trim();
                int dayOfWeekNum = -1;
                int startCa = 1;
                int endCa = 1;

                // Xử lý Thứ / Chủ nhật
                var lowerStr = timeStr.ToLower().Replace(" ", "");
                if (lowerStr.Contains("chủnhật") || lowerStr.Contains("chunhat") || lowerStr.Contains("cn"))
                {
                    dayOfWeekNum = 8;
                }
                else
                {
                    var dayMatch = Regex.Match(timeStr, @"(?:Thứ|Thu)[^\d]*(\d)", RegexOptions.IgnoreCase);
                    if (dayMatch.Success)
                    {
                        dayOfWeekNum = int.Parse(dayMatch.Groups[1].Value);
                    }
                    else
                    {
                        // Fallback: tìm số đầu tiên đứng trước chữ "Ca"
                        var fallbackMatch = Regex.Match(timeStr, @"(\d+).*?Ca", RegexOptions.IgnoreCase);
                        if (fallbackMatch.Success) dayOfWeekNum = int.Parse(fallbackMatch.Groups[1].Value);
                    }
                }

                // Xử lý Ca
                var caMatch = Regex.Match(timeStr, @"Ca\s*(\d+)(?:-(\d+))?", RegexOptions.IgnoreCase);
                if (caMatch.Success)
                {
                    startCa = int.Parse(caMatch.Groups[1].Value);
                    endCa = caMatch.Groups[2].Success ? int.Parse(caMatch.Groups[2].Value) : startCa;
                }
                else
                {
                    // Fallback nếu không có chữ Ca, lấy 2 số cuối
                    var allNums = Regex.Matches(timeStr, @"\d+");
                    if (allNums.Count >= 2)
                    {
                        startCa = int.Parse(allNums[allNums.Count - 2].Value);
                        endCa = int.Parse(allNums[allNums.Count - 1].Value);
                    }
                }

                if (dayOfWeekNum != -1)
                {
                    string startTime = "00:00";
                    string endTime = "00:00";

                    var timeRangeMatch = Regex.Match(timeStr, @"([0-1]?[0-9]|2[0-3]):([0-5][0-9])\s*-\s*([0-1]?[0-9]|2[0-3]):([0-5][0-9])");
                    if (timeRangeMatch.Success)
                    {
                        startTime = $"{timeRangeMatch.Groups[1].Value.PadLeft(2, '0')}:{timeRangeMatch.Groups[2].Value}";
                        endTime = $"{timeRangeMatch.Groups[3].Value.PadLeft(2, '0')}:{timeRangeMatch.Groups[4].Value}";
                    }
                    else
                    {
                        startTime = CaToTime.TryGetValue(startCa, out var startMatch) ? startMatch.Start : "00:00";
                        endTime = CaToTime.TryGetValue(endCa, out var endMatch) ? endMatch.End : "00:00";
                    }
                    var date = GetDateForDayOfWeek(dayOfWeekNum);

                    results.Add(new ParsedSchedule
                    {
                        DayOfWeek = dayOfWeekNum,
                        Date = date.ToString("yyyy-MM-dd"),
                        StartTime = startTime,
                        EndTime = endTime
                    });
                }
            }
            catch 
            {
                // Bỏ qua phần lỗi, tiếp tục parse phần khác
            }
        }
        return results;
    }

    /// <summary>
    /// Tính ngày thực tế trong tuần hiện tại dựa trên số Thứ (2-8)
    /// </summary>
    private static DateTime GetDateForDayOfWeek(int dayOfWeekNum)
    {
        var today = DateTime.UtcNow.AddHours(7).Date;
        // DayOfWeek trong C#: 0 = Sunday, 1 = Monday, ... 6 = Saturday
        int currentDayOfWeek = (int)today.DayOfWeek;
        if (currentDayOfWeek == 0) currentDayOfWeek = 7; // Convert Sunday to 7 để dễ tính toán

        // Trong hệ thống VN: Thứ 2 = 2, ..., Chủ Nhật = 8
        // Map currentDayOfWeek (1-7) sang (2-8)
        int currentDayNum = currentDayOfWeek + 1;

        int daysToAdd = dayOfWeekNum - currentDayNum;
        
        return today.AddDays(daysToAdd);
    }
}
