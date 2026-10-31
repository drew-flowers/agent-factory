using GdUnit4;
using static GdUnit4.Assertions;

namespace __NAME__.Tests;

[TestSuite]
public partial class MainTest
{
    [TestCase]
    [RequireGodotRuntime]
    public static void MainSceneLoads()
    {
        var scene = Godot.ResourceLoader.Load<Godot.PackedScene>("res://scenes/main.tscn");
        var main = AutoFree(scene.Instantiate<Main>());
        AssertThat(main).IsNotNull();
    }
}
