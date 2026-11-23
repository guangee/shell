# android:37.0.0.flutter

私有镜像标签：`hub.tulan.wang/zziaguan/android:37.0.0.flutter`

## 相对 36.1.1.flutter

| 项 | 说明 |
|------|------|
| Platform | 仅 `platforms;android-37.0`（API 37 起包名带小版本） |
| Build-Tools | 仅 `build-tools;37.0.0` |
| 其余 | JDK 17、NDK 28.2、CMake 3.22.1、Flutter stable、CI 工具同 36.1.1 |

不含 Flutter 的对应镜像：`android:37.0.0`。

## 构建推送

在 `shell` 仓库根目录：

```bash
export docker_hub_username=zziaguan
./build.sh android:37.0.0.flutter android/37.0.0.flutter

docker tag zziaguan/android:37.0.0.flutter hub.tulan.wang/zziaguan/android:37.0.0.flutter
docker push hub.tulan.wang/zziaguan/android:37.0.0.flutter
```

## 工程切换

```yaml
image: hub.tulan.wang/zziaguan/android:37.0.0.flutter
```
