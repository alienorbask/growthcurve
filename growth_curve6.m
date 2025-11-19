clear all
close all
warning=[];

% below are the well labels for various plate layouts. comment out all well
% labels except the one you want to use 

% 48 well plate 
% s = ["A1" "A2" "A3" "A4" "A5" "A6" "A7" "A8" "B1" "B2" "B3" "B4" "B5" "B6" "B7" "B8" "C1" "C2" "C3" "C4" "C5" "C6" "C7" "C8" "D1" "D2" "D3" "D4" "D5" "D6" "D7" "D8" "E1" "E2" "E3" "E4" "E5" "E6" "E7" "E8" "F1" "F2" "F3" "F4" "F5" "F6" "F7" "F8"];

% 24 well plate 
 s = ["A1" "A2" "A3" "A4" "A5" "A6" "B1" "B2" "B3" "B4" "B5" "B6" "C1" "C2" "C3" "C4" "C5" "C6" "D1" "D2" "D3" "D4" "D5" "D6"];
 
% 12 well plate 
% s = ["A1" "A2" "A3" "A4" "B1" "B2" "B3" "B4" "C1" "C2" "C3" "C4"]

% 96 well plate
% s = [ "A1" "A2" "A3" "A4" "A5" "A6" "A7" "A8" "A9" "A10" "A11" "A12" "B1" "B2" "B3" "B4" "B5" "B6" "B7" "B8" "B9" "B10" "B11" "B12" "C1" "C2" "C3" "C4" "C5" "C6" "C7" "C8" "C9" "C10" "C11" "C12" "D1" "D2" "D3" "D4" "D5" "D6" "D7" "D8" "D9" "D10" "D11" "D12" "E1" "E2" "E3" "E4" "E5" "E6" "E7" "E8" "E9" "E10" "E11" "E12" "F1" "F2" "F3" "F4" "F5" "F6" "F7" "F8" "F9" "F10" "F11" "F12" "G1" "G2" "G3" "G4" "G5" "G6" "G7" "G8" "G9" "G10" "G11" "G12" "H1" "H2" "H3" "H4" "H5" "H6" "H7" "H8" "H9" "H10" "H11" "H12"];
time_step=1.5; %time between data points collected in hours
MM = xlsread('/Users/baskevitch/Desktop/Nayak Lab/NAPs_manuscript/TGGOOTFA/final_mc1_comp_curves.xlsx','A1:Y184'); %MAKE SURE TO ADJUST THIS
%MM = xlsread('/Users/baskevitch/Documents/MATLAB/growth_curves/2025_09_08_values_only.xlsx','A1:Y140'); %MAKE SURE TO ADJUST THIS

M=log(MM(:,2:end)); % take log of the measurements (dependent variable only, not time)

LengthOfExperiment=size(MM,1); % (number of measurements taken) or size(M,1) -- 
NumberOfSamples=size(MM,2)-1; % or size(M,2) -- number of samples/replicates/... processed -- its given in your data (columns)

%%%parameters you might want to adjust
RWindow=8;  % number of consecutive data points (the old m has become RWindow)
% Rwindow=8 by default
start_H=50;  % the hours after which you start looking at the data -- relative to or counting forward from zero (0 <= start_index <= LengthOfExperiment - RWindow - end_index)
start_index=ceil(start_H/time_step);% index in file
end_index=10;    % the number of data points at the end after which you don't want to use data in Regression window --  relative to or counting backwards from LengthOfExperiment -- (0 <= end_index <= LengthOfExperiment - RWindow - start_index
P=1;         % collect Ball all regression windows (of length RWindow) that has R^2 values within P percent of  for the the best sample/well

%%%%start_index=start_index+1; %adjust up by one -- this was the old start_index -- skipped it, treated the adjustment below

intercept=zeros(size(M))*NaN; %this is too large array, in fact this should only have max LengthOfExperiment-start_index-end_index-RWindow+1 non-NaN rows
Top_intercept=intercept;
growth_rate=zeros(size(M))*NaN; %this is too large array, in fact this should only have max LengthOfExperiment-start_index-end_index-RWindow+1 non-NaN rows
Top_growth_rate=growth_rate;
Rsq=zeros(size(M))*NaN; %this is too large array, in fact this should only have max LengthOfExperiment-start_index-end_index-RWindow+1 non-NaN rows
Top_Rsq=Rsq;
T=time_step*(1:RWindow)'; % length of consecutive time points for the linear regression

for i=1:size(M,2) % go through column by column
    for j=(1+start_index):(LengthOfExperiment-end_index-(RWindow-1)) % start at time_step+start_H hours in column then shift down one by one
        w=M(j:j+(RWindow-1),i); % take RWindow consecutive points
        z=w(2:end)-w(1:end-1); %this is to see the differences between consecutive values to check for monotonicity
       
        if min(z)>0 % if the data points are monotonically increasing
          model1=fitlm(T+time_step*j,M(j:j+(RWindow-1),i)); % make the best fit linear model (here in the first argument we had the issue(!) )
          intercept(j,i)=table2array(model1.Coefficients(1,1)); % intercept identified
          growth_rate(j,i)=table2array(model1.Coefficients(2,1)); % slope identified
          Rsq(j,i)=model1.Rsquared.Ordinary;  % Rsquared values for the fit
        else
            intercept(j,i)=0; % if the points were not monotone we don't put a line through them
            growth_rate(j,i)=0;
            Rsq(j,i)=0;
            %%(here the first rows start_index and the last end_index rows are left zero without touching them anyway!)
        end
    end
   
    v=find(Rsq(:,i)==max(Rsq(:,i))); %find the best Rsquared value in the treated column (if several choose the first one)
    best_g(i)=growth_rate(v(1),i);  %record the growth rate where max Rsquared is achieved
    best_intercept(i)=intercept(v(1),i); %record the intercept where max Rsquared is achieved
    best_rsq(i)=Rsq(v(1),i); %record the best Rsquared value
   
    u=find(Rsq(:,i)>=(1-P/100)*max(Rsq(:,i))); %find all the Rsquared values within P percent of the best (highest) R^2 value in the treated column
    not_u=find(Rsq(:,i)<(1-P/100)*max(Rsq(:,i))); %find all the Rsquared values that are not within P percent of the best (highest) R^2 value in the treated column
    Top_intercept(u,i)=intercept(u,i);
    Top_growth_rate(u,i)=intercept(u,i);
    Top_Rsq(u,i)=Rsq(u,i);

       
    figure(i) % create a figure for each column (sample/well)
    plot(MM(:,1),MM(:,i+1),'b*') % plot the data
    xlabel('time (h)')
    ylabel('light attenuation') % rename if not proper
    eval('title([''experiment in well'' s(i)])')
    hold on
    plot((v(1):v(1)+(RWindow-1))*time_step,MM(v(1):v(1)+(RWindow-1),i+1),'r*') %color the points red where the best Rsquared was found
    if sum(Rsq(:,i)==0)>0.5*size(MM,1) % add a warning if there were not many sets of RWindow monotonically increasing points
        %just comment out this whole if statement if don't need it
        warning=[warning i];
        eval('title([''experiment in well'' s(i) ''possibly noisy data''])')
    end  
   
         txt = ['$$R^2=$$ ' num2str(best_rsq(i)) ]; %write the Rsquared value on the figure
         text(40,0.2,txt, 'Interpreter', 'latex')
         txt = ['growth rate= ' num2str(best_g(i)) ]; %write the growth rate on the figure
         text(40,0.13,txt, 'Interpreter', 'latex')
         txt = ['growth rate= ' num2str(best_intercept(i)) ]; %write the growth rate on the figure
         text(40,0.24,txt, 'Interpreter', 'latex')
   
   
end
best_g
best_rsq
best_intercept
Top_Rsq-Rsq

writematrix([best_g; best_intercept; best_rsq], "/Users/baskevitch/Desktop/Nayak Lab/NAPs_manuscript/TGGOOTFA/final_mc1_comp_output.xlsx")