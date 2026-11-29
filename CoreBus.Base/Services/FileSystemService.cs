using Avalonia.Controls;
using Avalonia.Platform.Storage;
using CoreBus.Base.Views;
using Services.Interfaces;
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace CoreBus.Base.Services;

public class FileSystemService : IFileSystemService
{
    private readonly ILocalizationService _localization;

    public FileSystemService(ILocalizationService localization)
    {
        _localization = localization ?? throw new ArgumentNullException(nameof(localization));
    }

    public async Task<string?> GetFilePath(string windowTitle, string pickerFileTypeName, IReadOnlyList<string>? patterns)
    {
        // Get top level from the current control. Alternatively, you can use Window reference instead.
        TopLevel? topLevel = TopLevel.GetTopLevel(MainWindow.Instance);

        if (topLevel != null)
        {
            var options = new FilePickerOpenOptions
            {
                Title = windowTitle,
                AllowMultiple = false
            };

            if (patterns != null)
            {
                options.FileTypeFilter = [new FilePickerFileType(pickerFileTypeName) { Patterns = patterns }];
            }

            // Start async operation to open the dialog.
            var files = await topLevel.StorageProvider.OpenFilePickerAsync(options);

            if (files.Count >= 1)
            {
                return files.First().TryGetLocalPath();
            }
        }

        return null;
    }

    public async Task<string?> GetFolderPath(string windowTitle)
    {
        // Get top level from the current control. Alternatively, you can use Window reference instead.
        TopLevel? topLevel = TopLevel.GetTopLevel(MainWindow.Instance);

        if (topLevel != null)
        {
            var folder = await topLevel.StorageProvider.OpenFolderPickerAsync(new FolderPickerOpenOptions
            {
                Title = windowTitle,
                AllowMultiple = false
            });

            if (folder != null && folder.Count > 0)
            {
                return folder.First().TryGetLocalPath();
            }
        }

        return null;
    }

    public void OpenUserManual()
    {
        var manualFileName = 
            string.Equals(_localization.CurrentLanguage.Code, "ru", StringComparison.OrdinalIgnoreCase)
                ? "UserManual_ru.pdf"
                : "UserManual_en.pdf";

        var manualPath = Path.Combine(AppContext.BaseDirectory, "Documentation", manualFileName);

        if (OperatingSystem.IsWindows())
        {
            Process.Start(new ProcessStartInfo
            {
                FileName = manualPath,
                UseShellExecute = true,
            });

            return;
        }

        if (OperatingSystem.IsLinux())
        {
            Process.Start(new ProcessStartInfo
            {
                FileName = "xdg-open",
                ArgumentList = { manualPath },
                UseShellExecute = false,
            });

            return;
        }

        throw new Exception(_localization.Get("CoreBase.UnsupportedOsType"));
    }

    public async Task OpenFolder(string folderPath)
    {
        var topLevel = TopLevel.GetTopLevel(MainWindow.Instance);

        var dirInfo = new DirectoryInfo(folderPath);

        if (Directory.Exists(folderPath) && topLevel != null)
        {
            bool successOpen = await topLevel.Launcher.LaunchDirectoryInfoAsync(dirInfo);

            if (!successOpen)
                throw new Exception(_localization.Get("Message.Error.OpenLogFolder"));
        }
    }
}
