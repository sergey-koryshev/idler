using System.Windows;

// All other assembly attributes are SDK-generated from MSBuild properties
// (Directory.Build.props, Version.props, Idler.csproj).
// ThemeInfo has no MSBuild property equivalent, so it lives here:
// it tells WPF to resolve custom control templates from Themes/Generic.xaml
// in this assembly (PopupDialogHost and friends depend on it).
[assembly: ThemeInfo(
    ResourceDictionaryLocation.None, // where theme specific resource dictionaries are located
                                     //(used if a resource is not found in the page,
                                     // or application resource dictionaries)
    ResourceDictionaryLocation.SourceAssembly // where the generic resource dictionary is located
                                              //(used if a resource is not found in the page,
                                              // app, or any theme specific resource dictionaries)
)]
