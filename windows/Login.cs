using Microsoft.Win32;
using System;
using System.IO;
using System.Security;
using System.Windows.Forms;

internal static class Login
{
    const string Run = @"Software\Microsoft\Windows\CurrentVersion\Run";
    const string Settings = @"Software\PathGrab";
    const string Name = "PathGrab";
    static string Command => "\"" + Application.ExecutablePath + "\"";

    internal static ToolStripMenuItem CreateItem(ContextMenuStrip menu)
    {
        var item = new ToolStripMenuItem("Start at login");
        void Update(bool? enabled = null, bool first = false)
        {
            try {
                using var settings = Registry.CurrentUser.CreateSubKey(Settings);
                using var run = Registry.CurrentUser.OpenSubKey(Run);
                var current = run?.GetValue(Name) as string;
                bool ours = string.Equals(current, Command, StringComparison.OrdinalIgnoreCase);
                if (first && settings.GetValue("LoginInitialized") == null) {
                    // Never override an existing entry or a later user opt-out.
                    settings.SetValue("LoginInitialized", 1);
                    if (current == null) enabled = true;
                }
                if (enabled is bool on) {
                    using var writable = Registry.CurrentUser.CreateSubKey(Run);
                    if (on) writable.SetValue(Name, Command);
                    else if (ours) writable.DeleteValue(Name, false);
                    ours = on;
                }
                item.Checked = ours;
                item.Text = "Start at login";
                item.ToolTipText = ours ? Application.ExecutablePath : "Start this copy when you sign in";
            } catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or SecurityException) {
                item.Text = "Start at login (unavailable)";
                item.ToolTipText = ex.Message;
                if (!first && enabled.HasValue) MessageBox.Show(ex.Message, "PathGrab");
            }
        }
        Update(first: true);
        menu.Opening += (_, _) => Update();
        item.Click += (_, _) => Update(!item.Checked);
        return item;
    }
}
