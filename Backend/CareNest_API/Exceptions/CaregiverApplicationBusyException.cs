namespace CareNest_API.Exceptions;

public sealed class CaregiverApplicationBusyException(string message, Exception innerException)
    : Exception(message, innerException);
