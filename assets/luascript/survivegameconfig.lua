

_G.ball_config = {
	catch_ball_range = 230,  					--抓球的范围
	catch_cd_tick = 23,						 	--抓球的间隔（tick为单位）
	normal_catch_maxv = 70,					    --正常碰球能把球抓到的球的最大速度
	invalid_catch_tick = 20;					--抓到球后的保护时间

	tackle_catch_maxv = 70,					    --铲球的时候能把球抓到球的最大速度
	tackle_cd_tick = 23,						--铲球的间隔（tick为单位）
	tackle_stop_motion = 40,					--停止铲球的速度
	tackle_initial_v = 200,						--铲球的初速度
	not_onground_tackle_radio = 0.4,			--铲球不在地面上时的速度衰减系数（0~1）
	tackle_box_ex_size = 45;					--铲球碰撞盒扩展范围
	tackle_box_ex_height = 0;					--铲球碰撞盒扩展高度

	pass_ball_uint = 1.4,					    --直球单位初速度（这个值乘于蓄力值为最终踢出去的初速度）
	pass_ball_uintY = 0.8,						--直球单位Y初速度（这个值乘于蓄力值为最终踢出去的Y初速度）
	pb_initial_motionY = 0,					    --直球时候的y方向默认初速度
	pb_jump_initial_motionY = 12,				--跳起来直球时候的y方向默认初速度
	pb_offset_motionY = 20,						--直球时候的y方向最大的偏移初速度
	pb_initial_minV = 170,						--直球最小初速度
	pb_jump_initial_minV = 80,					--跳起来直球最小初速度
	pb_full_charge_time = 0.5,					--直球蓄满力所需时间
	pb_keep_full_charge_time = 0.2,				--直球保持蓄满力的时间

	shoot_uint = 1.8,						    --射球单位初速度（这个值乘于蓄力值为最终踢出去的初速度）
	shoot_uintY = 0.5,						    --射球单位Y初速度（这个值乘于蓄力值为最终踢出去的Y初速度）				
	shoot_initial_motionY = 95,				    --射球时候的y方向默认初速度
	shoot_jump_initial_motionY = 135,			--跳起来射球时候的y方向默认初速度
	shoot_offset_motionY = 150,				    --射球时候的y方向最大的偏移初速度
	shoot_initial_minV = 90,					--射球最小初速度
	shoot_jump_initial_minV = 30,				--跳起来射球最小初速度
	shoot_full_charge_time = 0.7,				--射球蓄满力所需时间
	shoot_keep_full_charge_time = 0.2,			--射球保持蓄满力的时间

	ignore_delay_max_charge = 85,				--要瞬间踢出球的最大蓄力时间
	strength_charge = 85,						--大于这个值为大力踢球

	kick_ball_angularX_v = 300,					--踢球时的角速度(X方向)
	kick_ball_angularY_v = 0,					--踢球时的角速度(Y方向)
	kick_ball_angularZ_v = 0,				    --踢球时的角速度(Z方向)
	
	physXscene_gravity = -1800,					--物理场景重力
	phys_linear_damping = 0.5,					--运动阻尼
	phys_Angular_damping = 0.4,			    	--旋转阻尼
	phys_static_friciton = 0.5,					--球静摩擦力
	phys_dynamic_friciton = 0.5,				--球动摩擦力
	phys_restitution = 0.9,					    --球弹性系数
	phys_mass = 0.05,							--质量

	section_static_friciton = 0.35, 			--section静摩擦力
	section_dynamic_friciton = 0.35, 			--section动摩擦力
	section_restitution = 0.4, 			        --section弹性系数

	hit_ball_motionX = 130,						--打击球的时初速度（X）
	hit_ball_motionY = 300,					    --打击球的时初速度（Y）
	hit_ball_motionZ = 130,						--打击球的时初速度（Z）

	threshold = 700,							--碰撞阈值（用于播碰撞声音的）

	can_knock_up_motion = 50,					--球大于这个速度才能击飞生物和人
	ball_knock_up_motionX = 0.18,			    --击飞的速度系数(x)
	ball_knock_up_motionY = 0.18,			    --击飞的速度系数(y)
	ball_knock_up_motionZ = 0.18,			    --击飞的速度系数(z)

	football_way__move_ratio = 1.4,				--足球模式下影响的移动速度系数
	catch_ball_move_ratio = 0.9,			    --带球时影响的移动速度系数
	charge_move_speed_ratio = 0.4,				--蓄力时影响的移动速度系数
	
}

_G.rocket_config = {
	flying_v = 25,  					--升空飞行速度
	drop_v = -120,						--坠落速度
	landing_v = -15,					--降落速度
	add_v = 1,							--加速度
	add_max_v = 60,						--最大加速度
	rotate = 0.5,						--旋转角度
	landing_height = 100,				--降落点高度
	flying_ticks = 1000,				--飞行时间tick
	dismount_state = 31,				--可以降落点的状态 HOLD_STILL 1 LAUNCH_COUNTDOWN 2 BLAST_OFF 4 LANDING 8 DROP 16 （值=可以降落的状态相加值）
	
}

_G.npc_config = {
	namedisplay_dist = 500;				--生物头顶名字显示距离
	namedisplay_offset_y = 50;			--生物头顶名字显示高度
}

_G.physx_config = {
	enable = false;				--物理引擎是否启用
}

function ApplyBallConfig(config)
	print("kekeke ApplyBallConfig");

	if config then
		config.catch_ball_range 		= ball_config.catch_ball_range;
		config.catch_cd_tick			= ball_config.catch_cd_tick;
		config.normal_catch_maxv		= ball_config.normal_catch_maxv;
		config.invalid_catch_tick		= ball_config.invalid_catch_tick;

		config.tackle_catch_maxv		= ball_config.tackle_catch_maxv;
		config.tackle_cd_tick			= ball_config.tackle_cd_tick;
		config.tackle_stop_motion		= ball_config.tackle_stop_motion;
		config.tackle_initial_v 		= ball_config.tackle_initial_v;
		config.not_onground_tackle_radio = ball_config.not_onground_tackle_radio;
		config.tackle_box_ex_size 		= ball_config.tackle_box_ex_size;
		config.tackle_box_ex_height 	= ball_config.tackle_box_ex_height;

		config.pass_ball_uint 			= ball_config.pass_ball_uint;
		config.pass_ball_uintY			= ball_config.pass_ball_uintY;
		config.pb_initial_motionY 		= ball_config.pb_initial_motionY;
		config.pb_jump_initial_motionY	= ball_config.pb_jump_initial_motionY;
		config.pb_offset_motionY 		= ball_config.pb_offset_motionY;
		config.pb_initial_minV 			= ball_config.pb_initial_minV;
		config.pb_jump_initial_minV		= ball_config.pb_jump_initial_minV;
		config.pb_full_charge_time 		= ball_config.pb_full_charge_time;
		config.pb_keep_full_charge_time = ball_config.pb_keep_full_charge_time;

		config.shoot_uint 				= ball_config.shoot_uint;
		config.shoot_uintY 				= ball_config.shoot_uintY;
		config.shoot_initial_motionY 	= ball_config.shoot_initial_motionY;
		config.shoot_jump_initial_motionY = ball_config.shoot_jump_initial_motionY;
		config.shoot_offset_motionY 	= ball_config.shoot_offset_motionY;
		config.shoot_initial_minV 		= ball_config.shoot_initial_minV;
		config.shoot_jump_initial_minV  = ball_config.shoot_jump_initial_minV; 
		config.shoot_full_charge_time 	= ball_config.shoot_full_charge_time;
		config.shoot_keep_full_charge_time 	= ball_config.shoot_keep_full_charge_time;

		config.ignore_delay_max_charge 	= ball_config.ignore_delay_max_charge;
		config.strength_charge 			= ball_config.strength_charge;

		config.kick_ball_angularX_v 	= ball_config.kick_ball_angularX_v;
		config.kick_ball_angularY_v 	= ball_config.kick_ball_angularY_v;
		config.kick_ball_angularZ_v 	= ball_config.kick_ball_angularZ_v;
		
		config.physXscene_gravity 		= ball_config.physXscene_gravity;
		config.phys_linear_damping 		= ball_config.phys_linear_damping;
		config.phys_Angular_damping 	= ball_config.phys_Angular_damping;
		config.phys_static_friciton 	= ball_config.phys_static_friciton;
		config.phys_dynamic_friciton 	= ball_config.phys_dynamic_friciton;
		config.phys_restitution 		= ball_config.phys_restitution;
		config.phys_mass 				= ball_config.phys_mass;

		config.section_static_friciton 	= ball_config.section_static_friciton;
		config.section_dynamic_friciton = ball_config.section_dynamic_friciton;
		config.section_restitution 		= ball_config.section_restitution;

		config.hit_ball_motionX 		= ball_config.hit_ball_motionX;
		config.hit_ball_motionY 		= ball_config.hit_ball_motionY;
		config.hit_ball_motionZ 		= ball_config.hit_ball_motionZ;

		config.threshold 				= ball_config.threshold;

		config.can_knock_up_motion 		= ball_config.can_knock_up_motion;
		config.ball_knock_up_motionX 	= ball_config.ball_knock_up_motionX;
		config.ball_knock_up_motionY 	= ball_config.ball_knock_up_motionY;
		config.ball_knock_up_motionZ 	= ball_config.ball_knock_up_motionZ;

		config.football_way__move_ratio = ball_config.football_way__move_ratio;
		config.catch_ball_move_ratio 	= ball_config.catch_ball_move_ratio;
		config.charge_move_speed_ratio  = ball_config.charge_move_speed_ratio;
	else
		print("kekeke BallConfig nil");
	end
end

function ApplyRocketConfig(config)
	print("kekeke ApplyRocketConfig");
	if config then
		config.flying_v 		= rocket_config.flying_v;
		config.drop_v			= rocket_config.drop_v;
		config.landing_v		= rocket_config.landing_v;
		config.add_v			= rocket_config.add_v;

		config.add_max_v		= rocket_config.add_max_v;
		config.rotate			= rocket_config.rotate;
		config.landing_height	= rocket_config.landing_height;
		config.flying_ticks		= rocket_config.flying_ticks
		config.dismount_state	= rocket_config.dismount_state
	else
		print("kekeke RocketConfig nil");
	end
end

function ApplyNpcConfig(config)
	print("kekeke ApplyNpcConfig");

	if config then
		config.namedisplay_dist 		= npc_config.namedisplay_dist;
		config.namedisplay_offset_y		= npc_config.namedisplay_offset_y;
	else
		print("kekeke ApplyNpcConfig nil");
	end
end

function ApplyPhysXConfig(config)
	print("kekeke ApplyPhysXConfig");

	if config then
		config.enable 		= physx_config.enable;
	else
		print("kekeke ApplyPhysXConfig nil");
	end
end

function ApplySurviveGameConfig()
	print("kekeke ApplySurviveGameConfig");

	if WorldMgr and WorldMgr.getSurviveGameConfig then
		local config = WorldMgr:getSurviveGameConfig();
		if config then
			if config.ballconfig then
				ApplyBallConfig(config.ballconfig);
			end
			if config.rocketconfig then
				ApplyRocketConfig(config.rocketconfig);
			end
			if config.npcconfig then
				ApplyNpcConfig(config.npcconfig);
			end
			if config.physxconfig then
				ApplyPhysXConfig(config.physxconfig);
			end
		else
			print("kekeke getSurviveGameConfig nil");
		end
	else
		print("kekeke CurWorld nil or getSurviveGameConfig nil");
	end
end