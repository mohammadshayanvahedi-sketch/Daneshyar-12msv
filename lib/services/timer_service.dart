import 'dart:async';
enum TimerMode { focus, break_ }
class TimerService {
  TimerService({this.focusMinutes=25,this.breakMinutes=5,this.onTick});
  int focusMinutes, breakMinutes;
  Timer? _timer; int _secondsLeft=0; TimerMode _mode=TimerMode.focus; bool _running=false;
  TimerMode get mode=>_mode; int get secondsLeft=>_secondsLeft; bool get isRunning=>_running;
  final void Function(int secondsLeft,TimerMode mode,bool running)? onTick;
  void configure({int? focus,int? rest}){if(_running)return;if(focus!=null)focusMinutes=focus.clamp(1,180).toInt();if(rest!=null)breakMinutes=rest.clamp(1,60).toInt();_secondsLeft=( _mode==TimerMode.focus?focusMinutes:breakMinutes)*60;onTick?.call(_secondsLeft,_mode,_running);}
  void start(){if(_running)return;if(_secondsLeft==0)_secondsLeft=(_mode==TimerMode.focus?focusMinutes:breakMinutes)*60;_running=true;_timer?.cancel();onTick?.call(_secondsLeft,_mode,_running);_timer=Timer.periodic(const Duration(seconds:1),(timer){if(_secondsLeft<=1){_secondsLeft=0;_running=false;timer.cancel();_switchMode();}else{_secondsLeft--;}onTick?.call(_secondsLeft,_mode,_running);});}
  void pause(){if(!_running)return;_running=false;_timer?.cancel();onTick?.call(_secondsLeft,_mode,_running);}
  void reset(){_running=false;_timer?.cancel();_secondsLeft=(_mode==TimerMode.focus?focusMinutes:breakMinutes)*60;onTick?.call(_secondsLeft,_mode,_running);}
  void switchTo(TimerMode mode){_mode=mode;_secondsLeft=(mode==TimerMode.focus?focusMinutes:breakMinutes)*60;_running=false;_timer?.cancel();onTick?.call(_secondsLeft,_mode,_running);}
  void _switchMode(){_mode=_mode==TimerMode.focus?TimerMode.break_:TimerMode.focus;_secondsLeft=(_mode==TimerMode.focus?focusMinutes:breakMinutes)*60;}
  void dispose(){_timer?.cancel();_timer=null;_running=false;}
}
