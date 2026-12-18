using System;
using Microsoft.Win32;
using System.Windows.Forms;

static class LoginTests
{
    public static void Check()
    {
        const string run = @"Software\Microsoft\Windows\CurrentVersion\Run";
        const string settings = @"Software\PathGrab";
        using var key = Registry.CurrentUser.CreateSubKey(run);
        using var prefs = Registry.CurrentUser.CreateSubKey(settings);
        if (Environment.GetEnvironmentVariable("GITHUB_ACTIONS") != "true" ||
            key.GetValue("PathGrab") != null || prefs.GetValue("LoginInitialized") != null)
            throw new Exception("Expected a clean CI account");
        using var menu = new ContextMenuStrip();
        try {
            using var item = Login.CreateItem(menu);
            string command = "\"" + Application.ExecutablePath + "\"";
            if (!item.Checked || key.GetValue("PathGrab") as string != command)
                throw new Exception("Login default failed");
            item.PerformClick();
            using var next = Login.CreateItem(menu);
            if (next.Checked || key.GetValue("PathGrab") != null) throw new Exception("Opt-out lost");
            next.PerformClick();
            if (!next.Checked || key.GetValue("PathGrab") as string != command)
                throw new Exception("Re-enable failed");
            Console.WriteLine("Login default, opt-out and re-enable passed");
        } finally {
            key.DeleteValue("PathGrab", false);
            prefs.DeleteValue("LoginInitialized", false);
        }
    }
}
