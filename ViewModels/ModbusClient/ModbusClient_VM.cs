using Core.Clients;
using Core.Clients.DataTypes;
using Core.Models;
using Core.Models.Modbus.Message;
using Core.Models.Settings;
using MessageBox.Core;
using ReactiveUI.Reactive;
using Services.Interfaces;
using System.Collections.ObjectModel;
using System.Reactive;
using System.Reactive.Linq;
using ViewModels.ModbusClient.Manual;
using ViewModels.ModbusClient.Monitoring;

namespace ViewModels.ModbusClient;

public class ModbusClient_VM : ReactiveObject
{
    private bool ui_IsEnable = false;

    public bool UI_IsEnable
    {
        get => ui_IsEnable;
        set => this.RaiseAndSetIfChanged(ref ui_IsEnable, value);
    }

    private const string Modbus_TCP_Name = "Modbus TCP";
    public const string Modbus_RTU_Name = "Modbus RTU";
    public const string Modbus_ASCII_Name = "Modbus ASCII";
    private const string Modbus_RTU_over_TCP_Name = "Modbus RTU over TCP";
    private const string Modbus_ASCII_over_TCP_Name = "Modbus ASCII over TCP";

    private readonly ObservableCollection<string> _modbusTypes_SerialPortClient =
        new ObservableCollection<string>()
        {
                Modbus_RTU_Name, Modbus_ASCII_Name
        };

    private readonly ObservableCollection<string> _modbusTypes_IPClient =
        new ObservableCollection<string>()
        {
                Modbus_TCP_Name, Modbus_RTU_over_TCP_Name, Modbus_ASCII_over_TCP_Name
        };

    private ObservableCollection<string>? _availableModbusTypes;

    public ObservableCollection<string>? AvailableModbusTypes
    {
        get => _availableModbusTypes;
        set => this.RaiseAndSetIfChanged(ref _availableModbusTypes, value);
    }

    private string _selectedModbusType = string.Empty;

    public string SelectedModbusType
    {
        get => _selectedModbusType;
        set => this.RaiseAndSetIfChanged(ref _selectedModbusType, value);
    }

    private bool _changeModbusTypeIsEnabled = true;

    public bool ChangeModbusTypeIsEnabled
    {
        get => _changeModbusTypeIsEnabled;
        set => this.RaiseAndSetIfChanged(ref _changeModbusTypeIsEnabled, value);
    }

    private readonly ObservableAsPropertyHelper<bool> _buttonModbusScanner_IsEnabled;
    public bool ButtonModbusScanner_IsEnabled => _buttonModbusScanner_IsEnabled.Value;

    private bool _buttonModbusScanner_IsVisible = true;

    public bool ButtonModbusScanner_IsVisible
    {
        get => _buttonModbusScanner_IsVisible;
        set => this.RaiseAndSetIfChanged(ref _buttonModbusScanner_IsVisible, value);
    }

    private bool _isMonitoringMode;

    public bool IsMonitoringMode
    {
        get => _isMonitoringMode;
        set => this.RaiseAndSetIfChanged(ref _isMonitoringMode, value);
    }

    private object? _currentModeViewModel;

    public object? CurrentModeViewModel
    {
        get => _currentModeViewModel;
        set => this.RaiseAndSetIfChanged(ref _currentModeViewModel, value);
    }

    public ReactiveCommand<Unit, Unit> Command_Open_ModbusScanner { get; }
    public ReactiveCommand<Unit, Unit> Command_ClearData { get; }

    public static ModbusMessage? ModbusMessageType { get; private set; }

    private readonly IOpenChildWindowService _openChildWindow;
    private readonly IMessageBoxMainWindow _messageBox;
    private readonly ConnectedHost _connectedHostModel;
    private readonly Model_Settings _settingsModel;
    private readonly ModbusManualMode_VM _modbusManualMode_VM;
    private readonly ModbusMonitoring_VM _modbusMonitoring_VM;
    private readonly ILocalizationService _localization;

    public ModbusClient_VM(IOpenChildWindowService openChildWindow, IMessageBoxMainWindow messageBox,
        ConnectedHost connectedHostModel, Model_Settings settingsModel,
        ModbusManualMode_VM modbusManualMode_VM, ModbusMonitoring_VM modbusMonitoring_VM,
        ILocalizationService localization)
    {
        _openChildWindow = openChildWindow ?? throw new ArgumentNullException(nameof(openChildWindow));
        _messageBox = messageBox ?? throw new ArgumentNullException(nameof(messageBox));
        _connectedHostModel = connectedHostModel ?? throw new ArgumentNullException(nameof(connectedHostModel));
        _settingsModel = settingsModel ?? throw new ArgumentNullException(nameof(settingsModel));
        _modbusManualMode_VM = modbusManualMode_VM ?? throw new ArgumentNullException(nameof(modbusManualMode_VM));
        _modbusMonitoring_VM = modbusMonitoring_VM ?? throw new ArgumentNullException(nameof(modbusMonitoring_VM));
        _localization = localization ?? throw new ArgumentNullException(nameof(localization));

        _connectedHostModel.DeviceIsConnect += Model_DeviceIsConnect;
        _connectedHostModel.DeviceIsDisconnected += Model_DeviceIsDisconnected;

        _modbusMonitoring_VM.ModbusMonitoringStateChanged += (sender, monitoringState) =>
        {
            if (sender is not ModbusMonitoring_VM)
                return;

            ChangeModbusTypeIsEnabled = !monitoringState.IsRunning;
        };

        Command_Open_ModbusScanner = ReactiveCommand.CreateFromTask(_openChildWindow.ModbusScanner);
        Command_Open_ModbusScanner.ThrownExceptions.Subscribe(error => _messageBox.Show(_localization.Get("Message.Error.OpenModbusScannerWindow") + "\n\n" + error.Message, MessageType.Error, error));
        
        Command_ClearData = ReactiveCommand.Create(() =>
        {
            if (CurrentModeViewModel is ModbusManualMode_VM manualMode)
            {
                manualMode.ClearData();
            }

            else if (CurrentModeViewModel is ModbusMonitoring_VM modbusMonitoring)
            {
                modbusMonitoring.ClearData();
            }
        });
        Command_ClearData.ThrownExceptions.Subscribe(error => _messageBox.Show(_localization.Get("Message.Error.ClearData") + "\n\n" + error.Message, MessageType.Error, error));

        this.WhenAnyValue(x => x.SelectedModbusType)
            .WhereNotNull()
            .Subscribe(x =>
            {
                if (_connectedHostModel.HostIsConnect)
                {
                    switch (SelectedModbusType)
                    {
                        case Modbus_TCP_Name:
                            ModbusMessageType = new ModbusTCP_Message();
                            break;

                        case Modbus_RTU_Name:
                        case Modbus_RTU_over_TCP_Name:
                            ModbusMessageType = new ModbusRTU_Message();
                            break;

                        case Modbus_ASCII_Name:
                        case Modbus_ASCII_over_TCP_Name:
                            ModbusMessageType = new ModbusASCII_Message();
                            break;

                        default:
                            _messageBox.Show(_localization.Get("Message.Warning.UnknownModbusTypeMultiline", SelectedModbusType), MessageType.Warning);
                            return;
                    }

                    _modbusManualMode_VM.SetCheckSumVisiblity();
                }
            });

        var monitoringStateByMode = this
            .WhenAnyValue(x => x.CurrentModeViewModel)
            .Select(vm => vm is ModbusMonitoring_VM monitoringVM
                ? monitoringVM.WhenAnyValue(x => x.IsMonitoringRunning)
                : Observable.Return(false));

        _buttonModbusScanner_IsEnabled = this
            .WhenAnyValue(x => x.UI_IsEnable)
            .CombineLatest(
                Observable.Switch(monitoringStateByMode),
                (uiEnabled, isMonitoringRunning) => uiEnabled && !isMonitoringRunning)
            .ToProperty(this, x => x.ButtonModbusScanner_IsEnabled);

        // Действия после запуска приложения

        CurrentModeViewModel = _settingsModel.AppData.IsModbusMonitoringMode ? _modbusMonitoring_VM : _modbusManualMode_VM;

        IsMonitoringMode = _settingsModel.AppData.IsModbusMonitoringMode;
    }

    public async Task SwitchToMonitoringMode(bool value)
    {
        try
        {
            // Проверяем, нужно ли подтверждение
            if (CurrentModeViewModel is ModbusMonitoring_VM && _modbusMonitoring_VM.IsMonitoringRunning)
            {
                var result = await _messageBox.ShowYesNoDialog(_localization.Get("Message.Confirm.StopPollingAndExitMonitoring"), MessageType.Warning);

                if (result != MessageBoxResult.Yes)
                    return; // Отмена: IsMonitoringMode не меняется, контрол остаётся в исходном состоянии

                _modbusMonitoring_VM.StopPolling();
            }

            // Только здесь обновляем состояние — это запускает анимацию через OneWay биндинг
            IsMonitoringMode = value;
            _settingsModel.AppData.IsModbusMonitoringMode = value;
            CurrentModeViewModel = value ? _modbusMonitoring_VM : _modbusManualMode_VM;
        }

        catch (Exception error)
        {
            _messageBox.Show(_localization.Get("Message.Error.SwitchMonitoringMode") + "\n\n" + error.Message, MessageType.Error, error);
        }
    }

    private void Model_DeviceIsConnect(object? sender, IConnection? e)
    {
        if (e is IPClient)
        {
            AvailableModbusTypes = _modbusTypes_IPClient;

            ButtonModbusScanner_IsVisible = false;
        }

        else if (e is SerialPortClient)
        {
            AvailableModbusTypes = _modbusTypes_SerialPortClient;

            ButtonModbusScanner_IsVisible = true;
        }

        else
        {
            _messageBox.Show(_localization.Get("Message.Warning.UnknownConnectionTypeSimple"), MessageType.Warning);
            return;
        }

        SelectedModbusType = AvailableModbusTypes.Contains(SelectedModbusType) ? SelectedModbusType : AvailableModbusTypes.First();

        UI_IsEnable = true;
    }

    private void Model_DeviceIsDisconnected(object? sender, IConnection? e)
    {
        UI_IsEnable = false;

        ButtonModbusScanner_IsVisible = true;
    }
}
