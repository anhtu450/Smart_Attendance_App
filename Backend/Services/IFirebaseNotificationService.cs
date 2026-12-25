namespace Backend.Services;

public interface IFirebaseNotificationService
{
    Task<bool> SendNotificationAsync(string fcmToken, string title, string body, Dictionary<string, string>? data = null);
}
